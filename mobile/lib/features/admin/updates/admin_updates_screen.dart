import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../updates/data/app_update.dart';
import 'admin_updates_repository.dart';

Color updateTypeColor(UpdateType t) => switch (t) {
      UpdateType.update => AppColors.accent,
      UpdateType.announcement => AppColors.accentSoft,
      UpdateType.important => AppColors.error,
    };

class AdminUpdatesScreen extends ConsumerWidget {
  const AdminUpdatesScreen({super.key});

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, AppUpdate u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete post?'),
        content: Text('"${u.title}" will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(adminUpdatesRepositoryProvider).delete(u);
      if (context.mounted) _toast(context, 'Post deleted');
    } catch (e) {
      if (context.mounted) _toast(context, 'Failed: $e');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updates = ref.watch(adminUpdatesProvider);
    final textTheme = Theme.of(context).textTheme;
    final fmt = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Updates')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/updates/new'),
        icon: const Icon(Icons.add),
        label: const Text('New post'),
      ),
      body: updates.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          message: '$e',
          onRetry: () => ref.invalidate(adminUpdatesProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyView(
              title: 'No posts yet',
              message: 'Tap "New post" to publish your first update.',
              icon: Icons.campaign_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final u = list[i];
              final typeColor = updateTypeColor(u.type);
              final statusColor =
                  u.isPublished ? AppColors.success : AppColors.warning;

              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => context.push('/admin/updates/${u.id}'),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                u.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                u.createdAt != null
                                    ? fmt.format(u.createdAt!)
                                    : '',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  UpdateBadge(
                                    label: u.type.label,
                                    color: typeColor,
                                  ),
                                  const SizedBox(width: 8),
                                  UpdateBadge(
                                    label:
                                        u.isPublished ? 'Published' : 'Draft',
                                    color: statusColor,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (v) async {
                            switch (v) {
                              case 'edit':
                                context.push('/admin/updates/${u.id}');
                              case 'toggle':
                                try {
                                  await ref
                                      .read(adminUpdatesRepositoryProvider)
                                      .setPublished(u, !u.isPublished);
                                } catch (e) {
                                  if (context.mounted) {
                                    _toast(context, 'Failed: $e');
                                  }
                                }
                              case 'delete':
                                await _delete(context, ref, u);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit'),
                            ),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(
                                u.isPublished ? 'Unpublish' : 'Publish',
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class UpdateBadge extends StatelessWidget {
  const UpdateBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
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
    );
  }
}