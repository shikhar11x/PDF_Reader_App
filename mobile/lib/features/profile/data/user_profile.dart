import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_providers.dart';

enum SubscriptionStatus { none, active, expired, cancelled }

class Subscription {
  const Subscription({
    required this.status,
    this.planId,
    this.startAt,
    this.endAt,
  });

  final SubscriptionStatus status;
  final String? planId;
  final DateTime? startAt;
  final DateTime? endAt;

  factory Subscription.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const Subscription(status: SubscriptionStatus.none);

    final raw = map['status'] as String? ?? 'none';
    final status = SubscriptionStatus.values.firstWhere(
      (s) => s.name == raw,
      orElse: () => SubscriptionStatus.none,
    );

    return Subscription(
      status: status,
      planId: map['planId'] as String?,
      startAt: (map['startAt'] as Timestamp?)?.toDate(),
      endAt: (map['endAt'] as Timestamp?)?.toDate(),
    );
  }

  /// What the user really has right now. "active" with a missing or past
  /// end date counts as expired.
  SubscriptionStatus get effectiveStatus {
    if (status == SubscriptionStatus.active) {
      final end = endAt;
      if (end == null || !end.isAfter(DateTime.now())) {
        return SubscriptionStatus.expired;
      }
    }
    return status;
  }

  bool get isActive => effectiveStatus == SubscriptionStatus.active;

  int? get daysLeft {
    final end = endAt;
    if (!isActive || end == null) return null;
    return end.difference(DateTime.now()).inDays;
  }
}

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.subscription,
    required this.accessBlocked,
  });

  final String uid;
  final String email;
  final String displayName;
  final Subscription subscription;
  final bool accessBlocked;

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserProfile(
      uid: doc.id,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String? ?? '',
      subscription: Subscription.fromMap(
        data['subscription'] as Map<String, dynamic>?,
      ),
      accessBlocked: data['accessBlocked'] as bool? ?? false,
    );
  }
}

/// Live profile of the signed-in user (null when signed out or doc not
/// created yet).
final userProfileProvider = StreamProvider<UserProfile?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);

  return ref
      .watch(firestoreProvider)
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .map((doc) => doc.exists ? UserProfile.fromDoc(doc) : null);
});