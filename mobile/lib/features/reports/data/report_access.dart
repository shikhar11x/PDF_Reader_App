import '../../profile/data/user_profile.dart';
import 'report.dart';

/// Blocked users cannot open anything. Free reports are open to every
/// other signed-in user. Paid reports need an active subscription.
bool canOpenReport(Report report, UserProfile? profile) {
  if (profile == null || profile.accessBlocked) return false;
  if (report.access == ReportAccess.free) return true;
  return profile.subscription.isActive;
}