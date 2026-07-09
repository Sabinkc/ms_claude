import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class NoticeAudience {
  static const String all = 'all';
  static const String course = 'course';
  static const String batch = 'batch';
}

/// Mirrors `notices/{id}`.
class Notice {
  const Notice({
    required this.id,
    required this.title,
    required this.body,
    required this.audience,
    required this.targetId,
    required this.targetName,
    required this.createdBy,
    required this.createdByName,
    required this.createdByRole,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String audience;
  final String? targetId;
  final String? targetName;
  final String createdBy;
  final String createdByName;
  final String createdByRole;
  final DateTime createdAt;

  /// Whether this notice should show up for a user with the given
  /// [batchIds]. Admin/teacher feeds pass an empty list and rely on the
  /// audience being "all" or on viewing from a specific batch context.
  bool isVisibleForBatches(List<String> batchIds) {
    if (audience == NoticeAudience.all) return true;
    if (audience == NoticeAudience.batch) return batchIds.contains(targetId);
    return false;
  }

  factory Notice.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Notice(
      id: doc.id,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      audience: data['audience'] as String? ?? NoticeAudience.all,
      targetId: data['targetId'] as String?,
      targetName: data['targetName'] as String?,
      createdBy: data['createdBy'] as String? ?? '',
      createdByName: data['createdByName'] as String? ?? '',
      createdByRole: data['createdByRole'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
