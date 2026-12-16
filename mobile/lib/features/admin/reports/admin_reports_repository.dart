import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_providers.dart';
import '../../reports/data/report.dart';

class AdminReportsRepository {
  AdminReportsRepository(this._db, this._auth);

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');

  Stream<List<Report>> watchAll() {
    return _reports
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Report.fromDoc).toList());
  }

  Future<Report?> getById(String id) async {
    final doc = await _reports.doc(id).get();
    return doc.exists ? Report.fromDoc(doc) : null;
  }

  void _log(WriteBatch batch, String action, String reportId) {
    final admin = _auth.currentUser!;
    batch.set(_db.collection('activityLogs').doc(), {
      'actorId': admin.uid,
      'actorEmail': admin.email ?? '',
      'action': action,
      'targetType': 'report',
      'targetId': reportId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Creates a new report (id == null) or updates an existing one.
  Future<void> save({
    String? id,
    required String title,
    required String description,
    required String category,
    required ReportAccess access,
    required bool publish,
  }) async {
    final admin = _auth.currentUser!;
    final batch = _db.batch();
    final ref = id == null ? _reports.doc() : _reports.doc(id);

    final data = <String, dynamic>{
      'title': title.trim(),
      'titleLower': title.trim().toLowerCase(),
      'description': description.trim(),
      'categoryName': category,
      'accessLevel': access == ReportAccess.free ? 'free' : 'paid',
      'status': publish ? 'published' : 'draft',
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (id == null) {
      batch.set(ref, {
        ...data,
        'filePath': null,
        'thumbnailPath': null,
        'publishedAt': publish ? FieldValue.serverTimestamp() : null,
        'createdBy': admin.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _log(batch, 'Created report "${title.trim()}"', ref.id);
    } else {
      final current = await ref.get();
      final hasDate = current.data()?['publishedAt'] != null;
      batch.update(ref, {
        ...data,
        if (publish && !hasDate) 'publishedAt': FieldValue.serverTimestamp(),
      });
      _log(batch, 'Edited report "${title.trim()}"', ref.id);
    }

    await batch.commit();
  }

  Future<void> setPublished(Report report, bool publish) async {
    final batch = _db.batch();
    batch.update(_reports.doc(report.id), {
      'status': publish ? 'published' : 'draft',
      'updatedAt': FieldValue.serverTimestamp(),
      if (publish && report.publishedAt == null)
        'publishedAt': FieldValue.serverTimestamp(),
    });
    _log(
      batch,
      '${publish ? 'Published' : 'Unpublished'} report "${report.title}"',
      report.id,
    );
    await batch.commit();
  }

  Future<void> delete(Report report) async {
    final batch = _db.batch();
    batch.delete(_reports.doc(report.id));
    _log(batch, 'Deleted report "${report.title}"', report.id);
    await batch.commit();
  }
}

final adminReportsRepositoryProvider = Provider<AdminReportsRepository>(
  (ref) => AdminReportsRepository(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  ),
);

final adminReportsProvider = StreamProvider.autoDispose<List<Report>>(
  (ref) => ref.watch(adminReportsRepositoryProvider).watchAll(),
);

final adminReportProvider =
    FutureProvider.autoDispose.family<Report?, String>(
  (ref, id) => ref.watch(adminReportsRepositoryProvider).getById(id),
);