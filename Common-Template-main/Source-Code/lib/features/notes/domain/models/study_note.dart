import 'dart:convert';
import 'dart:typed_data';

import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Represents a study note shared inside a Study Circle.
class StudyNote {
  const StudyNote({
    required this.id,
    required this.circleId,
    required this.subjectId,
    required this.title,
    required this.content,
    required this.authorId,
    required this.authorName,
    required this.createdAt,
    this.tags = const [],
    this.attachmentName,
    this.attachmentType,
    this.attachmentSizeBytes,
    this.attachmentBase64,
  });

  final String id;
  final String circleId;
  final String subjectId;
  final String title;
  final String content;
  final String authorId;
  final String authorName;
  final DateTime createdAt;
  final List<String> tags;
  final String? attachmentName;
  final String? attachmentType;
  final int? attachmentSizeBytes;
  final String? attachmentBase64;

  StudySubject? get subject => SubjectCatalog.findById(subjectId);

  bool isAuthor(String? userId) => userId != null && authorId == userId;

  bool get hasAttachment =>
      attachmentName != null && attachmentName!.isNotEmpty;

  bool get isImageAttachment {
    final type = attachmentType?.toLowerCase() ?? '';
    return type == 'png' ||
        type == 'jpg' ||
        type == 'jpeg' ||
        type == 'webp' ||
        type == 'gif';
  }

  bool get isTextAttachment {
    final type = attachmentType?.toLowerCase() ?? '';
    return type == 'txt' || type == 'md';
  }

  Uint8List? get attachmentBytes {
    final encoded = attachmentBase64;
    if (encoded == null || encoded.isEmpty) return null;
    try {
      return base64Decode(encoded);
    } on FormatException {
      return null;
    }
  }

  String get attachmentSizeLabel {
    final bytes = attachmentSizeBytes;
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'circleId': circleId,
        'subjectId': subjectId,
        'title': title,
        'content': content,
        'authorId': authorId,
        'authorName': authorName,
        'createdAt': createdAt.toIso8601String(),
        'tags': tags,
        'attachmentName': attachmentName,
        'attachmentType': attachmentType,
        'attachmentSizeBytes': attachmentSizeBytes,
        'attachmentBase64': attachmentBase64,
      };

  factory StudyNote.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    return StudyNote(
      id: json['id'] as String,
      circleId: json['circleId'] as String,
      subjectId: json['subjectId'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      authorId: json['authorId'] as String,
      authorName: json['authorName'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      tags: rawTags is List
          ? rawTags.whereType<String>().toList()
          : const [],
      attachmentName: json['attachmentName'] as String?,
      attachmentType: json['attachmentType'] as String?,
      attachmentSizeBytes: json['attachmentSizeBytes'] as int?,
      attachmentBase64: json['attachmentBase64'] as String?,
    );
  }
}
