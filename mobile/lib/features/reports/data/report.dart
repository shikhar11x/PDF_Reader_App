import 'package:cloud_firestore/cloud_firestore.dart';

const reportCategories = [
  'Market',
  'Economy',
  'Company',
  'Sector',
  'Other',
];

enum ReportAccess { free, paid }

enum ReportStatus { draft, published }

class Report {
  const Report({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.access,
    required this.status,
    this.filePath,
    this.chunkCount = 0,
    this.createdAt,
    this.publishedAt,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final ReportAccess access;
  final ReportStatus status;
  final String? filePath;
  final int chunkCount;
  final DateTime? createdAt;
  final DateTime? publishedAt;

  bool get isPublished => status == ReportStatus.published;
  bool get hasFile => filePath != null && filePath!.isNotEmpty;

  factory Report.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Report(
      id: doc.id,
      title: d['title'] as String? ?? '',
      description: d['description'] as String? ?? '',
      category: d['categoryName'] as String? ?? 'Other',
      access: d['accessLevel'] == 'free'
          ? ReportAccess.free
          : ReportAccess.paid,
      status: d['status'] == 'published'
          ? ReportStatus.published
          : ReportStatus.draft,
      filePath: d['filePath'] as String?,
      chunkCount: (d['chunkCount'] as num?)?.toInt() ?? 0,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      publishedAt: (d['publishedAt'] as Timestamp?)?.toDate(),
    );
  }
}