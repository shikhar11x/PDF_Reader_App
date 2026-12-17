import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../viewer/secure_viewer_screen.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../profile/data/user_profile.dart';
import '../data/report.dart';
import '../data/report_access.dart';
import '../data/reports_repository.dart';

class ReportDetailScreen extends ConsumerWidget {
  const ReportDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(reportDetailProvider(id));
    final profile = ref.watch(userProfileProvider).value;
    final textTheme = Theme.of(context).textTheme;
    final fmt = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Report')),
      body: report.when(
        loading: () => const LoadingView(),
        error: (e, _) => const EmptyView(
          title: 'Report unavailable',
          message: 'This report is no longer available.',
          icon: Icons.visibility_off_outlined,
        ),
        data: (r) {
          if (r == null || !r.isPublished) {
            return const EmptyView(
              title: 'Report unavailable',
              message: 'This report is no longer available.',
              icon: Icons.visibility_off_outlined,
            );
          }

          final unlocked = canOpenReport(r, profile);
          final blocked = profile?.accessBlocked ?? false;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                r.title,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${r.category}'
                '${r.publishedAt != null ? ' · ${fmt.format(r.publishedAt!)}' : ''}'
                ' · ${r.access == ReportAccess.free ? 'Free' : 'Premium'}',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                r.description.isEmpty
                    ? 'No description provided.'
                    : r.description,
                style: textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 28),
              if (unlocked)
                AppButton(
                  label: 'Open report',
                  icon: Icons.menu_book_outlined,
                  onPressed: () {
                    if (!r.hasFile) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('PDF has not been uploaded yet.'),
                          ),
                        );
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SecureViewerScreen(report: r),
                      ),
                    );
                  },
                )
              else
                _LockedBox(
                  message: blocked
                      ? 'Your access has been restricted. Please contact support.'
                      : 'This is a premium report. Subscribe to unlock it. '
                            'Contact support to activate your plan.',
                ),
            ],
          );
        },
      ),
    );
  }
}

class _LockedBox extends StatelessWidget {
  const _LockedBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lock_outline, color: AppColors.warning),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}
