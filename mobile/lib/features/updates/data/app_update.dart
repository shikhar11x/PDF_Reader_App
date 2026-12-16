import 'package:cloud_firestore/cloud_firestore.dart';

enum UpdateType { update, announcement, important }

extension UpdateTypeX on UpdateType {
  String get label => switch (this) {
        UpdateType.update => 'Update',
        UpdateType.announcement => 'Announcement',
        UpdateType.important => 'Important',
      };
}

class AppUpdate {
  const AppUpdate({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isPublished,
    this.imagePath,
    this.createdAt,
    this.publishedAt,
  });

  final String id;
  final String title;
  final String body;
  final UpdateType type;
  final bool isPublished;
  final String? imagePath;
  final DateTime? createdAt;
  final DateTime? publishedAt;

  factory AppUpdate.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final rawType = d['type'] as String? ?? 'update';
    return AppUpdate(
      id: doc.id,
      title: d['title'] as String? ?? '',
      body: d['body'] as String? ?? '',
      type: UpdateType.values.firstWhere(
        (t) => t.name == rawType,
        orElse: () => UpdateType.update,
      ),
      isPublished: d['status'] == 'published',
      imagePath: d['imagePath'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      publishedAt: (d['publishedAt'] as Timestamp?)?.toDate(),
    );
  }
}