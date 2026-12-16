import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../profile/data/user_profile.dart';

class SubscriptionStatusCard extends StatelessWidget {
  const SubscriptionStatusCard({super.key, required this.subscription});

  final Subscription subscription;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fmt = DateFormat('d MMM yyyy');
    final status = subscription.effectiveStatus;

    late final Color color;
    late final IconData icon;
    late final String title;
    late final String message;

    switch (status) {
      case SubscriptionStatus.active:
        color = AppColors.success;
        icon = Icons.verified_outlined;
        title = 'Premium active';
        final days = subscription.daysLeft;
        message = 'Valid until ${fmt.format(subscription.endAt!)}'
            '${days != null ? ' ($days days left)' : ''}';
      case SubscriptionStatus.expired:
        color = AppColors.warning;
        icon = Icons.schedule_outlined;
        title = 'Subscription expired';
        message = subscription.endAt != null
            ? 'Expired on ${fmt.format(subscription.endAt!)}'
            : 'Contact support to renew your access.';
      case SubscriptionStatus.cancelled:
        color = AppColors.error;
        icon = Icons.block_outlined;
        title = 'Subscription cancelled';
        message = 'Contact support to restore your access.';
      case SubscriptionStatus.none:
        color = AppColors.accent;
        icon = Icons.lock_outline;
        title = 'Free plan';
        message = 'Subscribe to unlock all premium reports.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}