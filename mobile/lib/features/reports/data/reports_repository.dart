import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_providers.dart';
import 'report.dart';

/// Published reports, newest first.
/// The where() clause is required: Firestore rules only allow users to
/// read published reports, so the query must say so.
final publishedReportsProvider = StreamProvider.autoDispose<List<Report>>((
  ref,
) {
  return ref
      .watch(firestoreProvider)
      .collection('reports')
      .where('status', isEqualTo: 'published')
      .snapshots()
      .map((snap) {
    final list = snap.docs.map(Report.fromDoc).toList();
    final zero = DateTime.fromMillisecondsSinceEpoch(0);
    list.sort(
      (a, b) => (b.publishedAt ?? zero).compareTo(a.publishedAt ?? zero),
    );
    return list;
  });
});

/// One report (live). Errors if it gets unpublished or deleted while open.
final reportDetailProvider =
    StreamProvider.autoDispose.family<Report?, String>((ref, id) {
  return ref
      .watch(firestoreProvider)
      .collection('reports')
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Report.fromDoc(d) : null);
});