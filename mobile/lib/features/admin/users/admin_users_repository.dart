import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_providers.dart';
import '../../profile/data/user_profile.dart';

/// Subscription durations the admin can grant (days).
const subscriptionPlans = <String, int>{
  '1 month': 30,
  '3 months': 90,
  '6 months': 180,
  '1 year': 365,
};

class AdminUsersRepository {
  AdminUsersRepository(this._db, this._auth);

  final FirebaseFirestore _db;
  final dynamic _auth; // FirebaseAuth, kept loose to avoid extra imports

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  /// Newest users first, or prefix search on emailLower.
  Query<Map<String, dynamic>> listQuery(String search) {
    final q = search.trim().toLowerCase();
    if (q.isEmpty) {
      return _users.orderBy('createdAt', descending: true).limit(50);
    }
    return _users
        .orderBy('emailLower')
        .startAt([q])
        .endAt(['$q\uf8ff'])
        .limit(50);
  }

  Stream<UserProfile?> watchUser(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map((d) => d.exists ? UserProfile.fromDoc(d) : null);
  }

  Stream<List<Map<String, dynamic>>> watchHistory(String uid) {
    return _db
        .collection('subscriptions')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()).toList());
  }

  /// Activates or extends a subscription.
  /// If the user is still active, the new period is added after endAt.
  Future<void> grantSubscription({
    required UserProfile user,
    required String planLabel,
    required int days,
    String? note,
  }) async {
    final admin = _auth.currentUser;
    final now = DateTime.now();

    final currentEnd = user.subscription.endAt;
    final start = (user.subscription.isActive && currentEnd != null)
        ? currentEnd
        : now;
    final end = start.add(Duration(days: days));

    final batch = _db.batch();

    batch.update(_users.doc(user.uid), {
      'subscription': {
        'status': 'active',
        'planId': planLabel,
        'startAt': Timestamp.fromDate(now),
        'endAt': Timestamp.fromDate(end),
      },
    });

    batch.set(_db.collection('subscriptions').doc(), {
      'userId': user.uid,
      'planId': planLabel,
      'status': 'active',
      'startAt': Timestamp.fromDate(start),
      'endAt': Timestamp.fromDate(end),
      'source': 'manual',
      'grantedBy': admin.uid,
      'note': note ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.set(_db.collection('activityLogs').doc(), {
      'actorId': admin.uid,
      'actorEmail': admin.email ?? '',
      'action': 'Activated $planLabel for ${user.email}',
      'targetType': 'user',
      'targetId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Deactivates the subscription immediately.
  Future<void> revokeSubscription(UserProfile user) async {
    final admin = _auth.currentUser;
    final now = DateTime.now();

    final batch = _db.batch();

    batch.update(_users.doc(user.uid), {
      'subscription': {
        'status': 'cancelled',
        'planId': user.subscription.planId,
        'startAt': user.subscription.startAt == null
            ? null
            : Timestamp.fromDate(user.subscription.startAt!),
        'endAt': Timestamp.fromDate(now),
      },
    });

    batch.set(_db.collection('subscriptions').doc(), {
      'userId': user.uid,
      'planId': user.subscription.planId,
      'status': 'cancelled',
      'startAt': user.subscription.startAt == null
          ? null
          : Timestamp.fromDate(user.subscription.startAt!),
      'endAt': Timestamp.fromDate(now),
      'source': 'manual',
      'grantedBy': admin.uid,
      'note': 'Deactivated by admin',
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.set(_db.collection('activityLogs').doc(), {
      'actorId': admin.uid,
      'actorEmail': admin.email ?? '',
      'action': 'Deactivated subscription for ${user.email}',
      'targetType': 'user',
      'targetId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> setBlocked(UserProfile user, bool blocked) async {
    final admin = _auth.currentUser;
    final batch = _db.batch();

    batch.update(_users.doc(user.uid), {'accessBlocked': blocked});

    batch.set(_db.collection('activityLogs').doc(), {
      'actorId': admin.uid,
      'actorEmail': admin.email ?? '',
      'action':
          '${blocked ? 'Blocked' : 'Unblocked'} access for ${user.email}',
      'targetType': 'user',
      'targetId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}

final adminUsersRepositoryProvider = Provider<AdminUsersRepository>(
  (ref) => AdminUsersRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);

final adminUserProvider =
    StreamProvider.autoDispose.family<UserProfile?, String>(
  (ref, uid) => ref.watch(adminUsersRepositoryProvider).watchUser(uid),
);

final adminUserHistoryProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>(
  (ref, uid) => ref.watch(adminUsersRepositoryProvider).watchHistory(uid),
);

/// Search text typed on the users screen.
class AdminUserSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final adminUserSearchProvider =
    NotifierProvider.autoDispose<AdminUserSearchNotifier, String>(
  AdminUserSearchNotifier.new,
);

/// Result list for the current search (live).
final adminUserListProvider =
    StreamProvider.autoDispose<List<UserProfile>>((ref) {
  final search = ref.watch(adminUserSearchProvider);
  return ref
      .watch(adminUsersRepositoryProvider)
      .listQuery(search)
      .snapshots()
      .map((s) => s.docs.map(UserProfile.fromDoc).toList());
});