import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_providers.dart';
import '../../updates/data/app_update.dart';

class AdminUpdatesRepository {
  AdminUpdatesRepository(this._db, this._auth);

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _updates =>
      _db.collection('updates');

  Stream<List<AppUpdate>> watchAll() {
    return _updates
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(AppUpdate.fromDoc).toList());
  }

  Future<AppUpdate?> getById(String id) async {
    final doc = await _updates.doc(id).get();
    return doc.exists ? AppUpdate.fromDoc(doc) : null;
  }

  void _log(WriteBatch batch, String action, String id) {
    final admin = _auth.currentUser!;
    batch.set(_db.collection('activityLogs').doc(), {
      'actorId': admin.uid,
      'actorEmail': admin.email ?? '',
      'action': action,
      'targetType': 'update',
      'targetId': id,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Creates (existing == null) or edits a post.
  Future<void> save({
    AppUpdate? existing,
    required String title,
    required String body,
    required UpdateType type,
    required bool publish,
  }) async {
    final admin = _auth.currentUser!;
    final batch = _db.batch();
    final ref = existing == null ? _updates.doc() : _updates.doc(existing.id);

    final data = <String, dynamic>{
      'title': title.trim(),
      'titleLower': title.trim().toLowerCase(),
      'body': body.trim(),
      'type': type.name,
      'status': publish ? 'published' : 'draft',
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (existing == null) {
      batch.set(ref, {
        ...data,
        'imagePath': null,
        'pushSent': false,
        'publishedAt': publish ? FieldValue.serverTimestamp() : null,
        'createdBy': admin.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _log(batch, 'Created post "${title.trim()}"', ref.id);
    } else {
      batch.update(ref, {
        ...data,
        if (publish && existing.publishedAt == null)
          'publishedAt': FieldValue.serverTimestamp(),
      });
      _log(batch, 'Edited post "${title.trim()}"', ref.id);
    }

    await batch.commit();
  }

  Future<void> setPublished(AppUpdate u, bool publish) async {
    final batch = _db.batch();
    batch.update(_updates.doc(u.id), {
      'status': publish ? 'published' : 'draft',
      'updatedAt': FieldValue.serverTimestamp(),
      if (publish && u.publishedAt == null)
        'publishedAt': FieldValue.serverTimestamp(),
    });
    _log(
      batch,
      '${publish ? 'Published' : 'Unpublished'} post "${u.title}"',
      u.id,
    );
    await batch.commit();
  }

  Future<void> delete(AppUpdate u) async {
    final batch = _db.batch();
    batch.delete(_updates.doc(u.id));
    _log(batch, 'Deleted post "${u.title}"', u.id);
    await batch.commit();
  }
}

final adminUpdatesRepositoryProvider = Provider<AdminUpdatesRepository>(
  (ref) => AdminUpdatesRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);

final adminUpdatesProvider = StreamProvider.autoDispose<List<AppUpdate>>(
  (ref) => ref.watch(adminUpdatesRepositoryProvider).watchAll(),
);

final adminUpdateProvider =
    FutureProvider.autoDispose.family<AppUpdate?, String>(
  (ref, id) => ref.watch(adminUpdatesRepositoryProvider).getById(id),
);