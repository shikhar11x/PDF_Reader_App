import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../profile/data/user_profile.dart';
import 'admin_users_repository.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(adminUserListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onChanged: (v) =>
                  ref.read(adminUserSearchProvider.notifier).set(v),
              decoration: InputDecoration(
                hintText: 'Search by email',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _controller.clear();
                          ref.read(adminUserSearchProvider.notifier).set('');
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: users.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(
                message: '$e',
                onRetry: () => ref.invalidate(adminUserListProvider),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return const EmptyView(
                    title: 'No users found',
                    message: 'Try a different search.',
                    icon: Icons.person_search_outlined,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _UserTile(user: list[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    final status = user.subscription.effectiveStatus;

    final (label, color) = switch (status) {
      SubscriptionStatus.active => ('Active', AppColors.success),
      SubscriptionStatus.expired => ('Expired', AppColors.warning),
      SubscriptionStatus.cancelled => ('Cancelled', AppColors.error),
      SubscriptionStatus.none => ('Free', AppColors.textMuted),
    };

    final name =
        user.displayName.trim().isEmpty ? user.email : user.displayName.trim();

    return Card(
      child: ListTile(
        onTap: () => context.push('/admin/users/${user.uid}'),
        leading: CircleAvatar(
          backgroundColor: AppColors.accent.withValues(alpha: 0.2),
          child: Text(
            name.characters.first.toUpperCase(),
            style: const TextStyle(color: AppColors.accentSoft),
          ),
        ),
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          user.email,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (user.accessBlocked)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.block, size: 18, color: AppColors.error),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}