import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Categories for organizing study documents inside each subject.
enum MaterialKind {
  pdf('PDF', Icons.picture_as_pdf_rounded, Color(0xFFDC2626)),
  slides('Slides', Icons.slideshow_rounded, Color(0xFFD97706)),
  pastPaper('Past Paper', Icons.quiz_rounded, Color(0xFF7C3AED)),
  cheatSheet('Cheat Sheet', Icons.flash_on_rounded, Color(0xFF0D9488)),
  document('Document', Icons.description_rounded, Color(0xFF2563EB)),
  image('Image', Icons.image_rounded, Color(0xFFDB2777));

  const MaterialKind(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static MaterialKind fromName(String? value) {
    for (final kind in MaterialKind.values) {
      if (kind.name == value) return kind;
    }
    return MaterialKind.document;
  }
}

/// Represents a study document organized under a specific [StudySubject].
class StudyMaterial {
  const StudyMaterial({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.description,
    required this.kind,
    required this.fileName,
    required this.uploadedById,
    required this.uploadedByName,
    required this.uploadedAt,
    this.fileSizeBytes = 0,
    this.fileExtension = '',
    this.fileBase64,
    this.isBookmarked = false,
  });

  final String id;
  final String subjectId;
  final String title;
  final String description;
  final MaterialKind kind;
  final String fileName;
  final String uploadedById;
  final String uploadedByName;
  final DateTime uploadedAt;
  final int fileSizeBytes;
  final String fileExtension;
  final String? fileBase64;
  final bool isBookmarked;

  StudySubject? get subject => SubjectCatalog.findById(subjectId);

  bool isOwner(String? userId) => userId != null && uploadedById == userId;

  bool get isImage {
    final ext = fileExtension.toLowerCase();
    return ext == 'png' ||
        ext == 'jpg' ||
        ext == 'jpeg' ||
        ext == 'webp' ||
        ext == 'gif';
  }

  bool get isText {
    final ext = fileExtension.toLowerCase();
    return ext == 'txt' || ext == 'md';
  }

  Uint8List? get fileBytes {
    final encoded = fileBase64;
    if (encoded == null || encoded.isEmpty) return null;
    try {
      return base64Decode(encoded);
    } on FormatException {
      return null;
    }
  }

  String get fileSizeLabel {
    if (fileSizeBytes <= 0) return '—';
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  StudyMaterial copyWith({bool? isBookmarked}) {
    return StudyMaterial(
      id: id,
      subjectId: subjectId,
      title: title,
      description: description,
      kind: kind,
      fileName: fileName,
      uploadedById: uploadedById,
      uploadedByName: uploadedByName,
      uploadedAt: uploadedAt,
      fileSizeBytes: fileSizeBytes,
      fileExtension: fileExtension,
      fileBase64: fileBase64,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'subjectId': subjectId,
        'title': title,
        'description': description,
        'kind': kind.name,
        'fileName': fileName,
        'uploadedById': uploadedById,
        'uploadedByName': uploadedByName,
        'uploadedAt': uploadedAt.toIso8601String(),
        'fileSizeBytes': fileSizeBytes,
        'fileExtension': fileExtension,
        'fileBase64': fileBase64,
        'isBookmarked': isBookmarked,
      };

  factory StudyMaterial.fromJson(Map<String, dynamic> json) {
    return StudyMaterial(
      id: json['id'] as String,
      subjectId: json['subjectId'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      kind: MaterialKind.fromName(json['kind'] as String?),
      fileName: json['fileName'] as String,
      uploadedById: json['uploadedById'] as String,
      uploadedByName: json['uploadedByName'] as String,
      uploadedAt: DateTime.parse(json['uploadedAt'] as String),
      fileSizeBytes: (json['fileSizeBytes'] as int?) ?? 0,
      fileExtension: (json['fileExtension'] as String?) ?? '',
      fileBase64: json['fileBase64'] as String?,
      isBookmarked: (json['isBookmarked'] as bool?) ?? false,
    );
  }
}
