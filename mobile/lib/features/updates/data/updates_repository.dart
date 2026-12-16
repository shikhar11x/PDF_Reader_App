import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_providers.dart';
import 'app_update.dart';

/// Published posts, newest first.
final publishedUpdatesProvider = StreamProvider.autoDispose<List<AppUpdate>>((
  ref,
) {
  return ref
      .watch(firestoreProvider)
      .collection('updates')
      .where('status', isEqualTo: 'published')
      .snapshots()
      .map((snap) {
    final list = snap.docs.map(AppUpdate.fromDoc).toList();
    final zero = DateTime.fromMillisecondsSinceEpoch(0);
    list.sort(
      (a, b) => (b.publishedAt ?? zero).compareTo(a.publishedAt ?? zero),
    );
    return list;
  });
});

/// One post (live).
final updateDetailProvider =
    StreamProvider.autoDispose.family<AppUpdate?, String>((ref, id) {
  return ref
      .watch(firestoreProvider)
      .collection('updates')
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? AppUpdate.fromDoc(d) : null);
});