import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum UserRole { user, admin }

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

/// Emits the signed-in user, or null when signed out.
final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(firebaseAuthProvider).authStateChanges(),
);

/// Role comes from Firestore, never from local state.
/// A user is admin only if /admins/{uid} exists. The same check is
/// enforced by Firestore Security Rules.
final userRoleProvider = FutureProvider<UserRole>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return UserRole.user;

  final doc = await ref
      .watch(firestoreProvider)
      .collection('admins')
      .doc(user.uid)
      .get();

  return doc.exists ? UserRole.admin : UserRole.user;
});