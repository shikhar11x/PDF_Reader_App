import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../admin/updates/admin_updates_screen.dart'
    show UpdateBadge, updateTypeColor;
import '../data/app_update.dart';
import '../data/updates_repository.dart';

class UpdateDetailScreen extends ConsumerWidget {
  const UpdateDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(updateDetailProvider(id));
    final textTheme = Theme.of(context).textTheme;
    final fmt = DateFormat('d MMM yyyy, h:mm a');

    return Scaffold(
      appBar: AppBar(title: const Text('Update')),
      body: update.when(
        loading: () => const LoadingView(),
        error: (e, _) => const EmptyView(
          title: 'Post unavailable',
          message: 'This post is no longer available.',
          icon: Icons.visibility_off_outlined,
        ),
        data: (u) {
          if (u == null || !u.isPublished) {
            return const EmptyView(
              title: 'Post unavailable',
              message: 'This post is no longer available.',
              icon: Icons.visibility_off_outlined,
            );
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: UpdateBadge(
                  label: u.type.label,
                  color: updateTypeColor(u.type),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                u.title,
                style: textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (u.publishedAt != null) ...[
                const SizedBox(height: 8),
                Text(
                  fmt.format(u.publishedAt!),
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ],
              const SizedBox(height: 20),
              SelectableText(
                u.body,
                style: textTheme.bodyLarge?.copyWith(height: 1.6),
              ),
            ],
          );
        },
      ),
    );
  }
}