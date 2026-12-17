import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/data/auth_providers.dart';

class ReportFileException implements Exception {
  const ReportFileException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ReportFileRepository {
  ReportFileRepository(this._db);
  final FirebaseFirestore _db;

  /// Downloads all chunks and joins them in memory. Nothing is saved to disk.
  Future<Uint8List> load(String reportId, {required int expectedChunks}) async {
    try {
      final snap = await _db
          .collection('reports')
          .doc(reportId)
          .collection('chunks')
          .orderBy('index')
          .get();

      if (snap.docs.isEmpty) {
        throw const ReportFileException('PDF has not been uploaded yet.');
      }
      if (expectedChunks > 0 && snap.docs.length != expectedChunks) {
        throw const ReportFileException(
          'The file is incomplete. Please try again later.',
        );
      }

      final parts = snap.docs
          .map((d) => (d.data()['data'] as Blob).bytes)
          .toList();
      final total = parts.fold<int>(0, (s, p) => s + p.length);
      final out = Uint8List(total);
      var offset = 0;
      for (final p in parts) {
        out.setRange(offset, offset + p.length, p);
        offset += p.length;
      }
      return out;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const ReportFileException(
          'Access denied. Your subscription may have expired or access was restricted.',
        );
      }
      throw const ReportFileException('Could not load the report. Check your connection.');
    }
  }
}

final reportFileRepositoryProvider = Provider<ReportFileRepository>(
  (ref) => ReportFileRepository(ref.watch(firestoreProvider)),
);