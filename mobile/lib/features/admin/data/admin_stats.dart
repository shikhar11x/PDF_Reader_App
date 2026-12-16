import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_providers.dart';

class AdminStats {
  const AdminStats({
    required this.totalUsers,
    required this.activeUsers,
    required this.expiredUsers,
    required this.totalReports,
  });

  final int totalUsers;
  final int activeUsers;
  final int expiredUsers;
  final int totalReports;
}

Future<int> _count(Query<Map<String, dynamic>> query) async {
  final snap = await query.count().get();
  return snap.count ?? 0;
}

/// Dashboard numbers. Auto-disposes so pull-to-refresh always re-fetches.
final adminStatsProvider = FutureProvider.autoDispose<AdminStats>((ref) async {
  final db = ref.watch(firestoreProvider);
  final users = db.collection('users');
  final now = Timestamp.now();

  final results = await Future.wait([
    _count(users),
    // status == active AND endAt in the future  -> really active
    _count(users
        .where('subscription.status', isEqualTo: 'active')
        .where('subscription.endAt', isGreaterThan: now)),
    // every user still marked active (including lapsed ones)
    _count(users.where('subscription.status', isEqualTo: 'active')),
    _count(users.where('subscription.status', isEqualTo: 'expired')),
    _count(db.collection('reports')),
  ]);

  final total = results[0];
  final active = results[1];
  final markedActive = results[2];
  final markedExpired = results[3];
  final reports = results[4];

  // Marked "active" but past endAt (or no endAt) counts as expired,
  // same rule the user app uses.
  final expired = markedExpired + (markedActive - active);

  return AdminStats(
    totalUsers: total,
    activeUsers: active,
    expiredUsers: expired,
    totalReports: reports,
  );
});

class ActivityItem {
  const ActivityItem({
    required this.action,
    required this.actorEmail,
    this.createdAt,
  });

  final String action;
  final String actorEmail;
  final DateTime? createdAt;
}

/// Latest 5 admin actions (live).
final recentActivityProvider = StreamProvider.autoDispose<List<ActivityItem>>(
  (ref) {
    return ref
        .watch(firestoreProvider)
        .collection('activityLogs')
        .orderBy('createdAt', descending: true)
        .limit(5)
        .snapshots()
        .map(
          (s) => s.docs.map((d) {
            final data = d.data();
            return ActivityItem(
              action: data['action'] as String? ?? '',
              actorEmail: data['actorEmail'] as String? ?? '',
              createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
            );
          }).toList(),
        );
  },
);