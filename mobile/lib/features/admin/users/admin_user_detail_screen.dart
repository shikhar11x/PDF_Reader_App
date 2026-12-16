import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../profile/data/user_profile.dart';
import '../../subscription/presentation/subscription_status_card.dart';
import 'admin_users_repository.dart';

class AdminUserDetailScreen extends ConsumerWidget {
  const AdminUserDetailScreen({super.key, required this.uid});

  final String uid;

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _grant(
    BuildContext context,
    WidgetRef ref,
    UserProfile user,
  ) async {
    final choice = await showModalBottomSheet<MapEntry<String, int>>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Choose duration',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            for (final e in subscriptionPlans.entries)
              ListTile(
                title: Text(e.key),
                subtitle: Text('${e.value} days'),
                onTap: () => Navigator.pop(ctx, e),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null) return;

    try {
      await ref.read(adminUsersRepositoryProvider).grantSubscription(
            user: user,
            planLabel: choice.key,
            days: choice.value,
          );
      if (context.mounted) _toast(context, 'Subscription activated');
    } catch (e) {
      if (context.mounted) _toast(context, 'Failed: $e');
    }
  }

  Future<bool> _confirm(BuildContext context, String title, String body) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(adminUserProvider(uid));
    final history = ref.watch(adminUserHistoryProvider(uid));
    final textTheme = Theme.of(context).textTheme;
    final fmt = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('User details')),
      body: userAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(message: '$e'),
        data: (user) {
          if (user == null) {
            return const EmptyView(title: 'User not found');
          }

          final name = user.displayName.trim().isEmpty
              ? 'No name'
              : user.displayName.trim();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                name,
                style: textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                user.email,
                style: textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              SubscriptionStatusCard(subscription: user.subscription),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _grant(context, ref, user),
                icon: const Icon(Icons.add_card_outlined),
                label: Text(
                  user.subscription.isActive
                      ? 'Extend subscription'
                      : 'Activate subscription',
                ),
              ),
              if (user.subscription.isActive) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await _confirm(
                      context,
                      'Deactivate subscription?',
                      'This user will lose access to paid reports immediately.',
                    );
                    if (!ok) return;
                    try {
                      await ref
                          .read(adminUsersRepositoryProvider)
                          .revokeSubscription(user);
                      if (context.mounted) _toast(context, 'Deactivated');
                    } catch (e) {
                      if (context.mounted) _toast(context, 'Failed: $e');
                    }
                  },
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Deactivate subscription'),
                ),
              ],
              const SizedBox(height: 24),
              Card(
                child: SwitchListTile(
                  title: const Text('Block access'),
                  subtitle: const Text('Blocked users cannot open reports'),
                  value: user.accessBlocked,
                  onChanged: (v) async {
                    try {
                      await ref
                          .read(adminUsersRepositoryProvider)
                          .setBlocked(user, v);
                    } catch (e) {
                      if (context.mounted) _toast(context, 'Failed: $e');
                    }
                  },
                ),
              ),
              const SizedBox(height: 28),
              Text('Subscription history', style: textTheme.titleMedium),
              const SizedBox(height: 12),
              history.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: LoadingView(),
                ),
                error: (e, _) => Text(
                  'Could not load history.\n$e',
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No subscription history.',
                          style: textTheme.bodyMedium
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                    );
                  }
                  return Card(
                    child: Column(
                      children: [
                        for (final h in items)
                          ListTile(
                            leading: Icon(
                              h['status'] == 'active'
                                  ? Icons.check_circle_outline
                                  : Icons.cancel_outlined,
                              color: h['status'] == 'active'
                                  ? AppColors.success
                                  : AppColors.error,
                            ),
                            title: Text('${h['planId'] ?? '-'}'),
                            subtitle: Text(
                              '${_d(h['startAt'], fmt)} → ${_d(h['endAt'], fmt)}',
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  String _d(dynamic ts, DateFormat fmt) =>
      ts is Timestamp ? fmt.format(ts.toDate()) : '-';
}