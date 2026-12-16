import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../admin/updates/admin_updates_screen.dart'
    show UpdateBadge, updateTypeColor;
import '../data/app_update.dart';
import '../data/updates_repository.dart';

class UpdatesScreen extends ConsumerWidget {
  const UpdatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updates = ref.watch(publishedUpdatesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Updates')),
      body: updates.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          message: 'Could not load updates.',
          onRetry: () => ref.invalidate(publishedUpdatesProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyView(
              title: 'No updates yet',
              message: 'Announcements and news will appear here.',
              icon: Icons.campaign_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _UpdateCard(update: list[i]),
          );
        },
      ),
    );
  }
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard({required this.update});

  final AppUpdate update;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fmt = DateFormat('d MMM yyyy');
    final important = update.type == UpdateType.important;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: important
              ? AppColors.error.withValues(alpha: 0.5)
              : AppColors.divider,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/updates/${update.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UpdateBadge(
                    label: update.type.label,
                    color: updateTypeColor(update.type),
                  ),
                  const Spacer(),
                  if (update.publishedAt != null)
                    Text(
                      fmt.format(update.publishedAt!),
                      style: textTheme.bodySmall
                          ?.copyWith(color: AppColors.textMuted),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                update.title,
                style: textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                update.body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}