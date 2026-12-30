import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Represents a collaborative study circle grouped by subject and class.
class StudyCircle {
  const StudyCircle({
    required this.id,
    required this.name,
    required this.subjectId,
    required this.classLevel,
    this.sectionLabel = '',
    required this.description,
    required this.meetingSchedule,
    this.maxMembers = 12,
    required this.createdById,
    required this.createdByName,
    required this.memberIds,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String subjectId;
  final String classLevel;
  final String sectionLabel;
  final String description;
  final String meetingSchedule;
  final int maxMembers;
  final String createdById;
  final String createdByName;
  final List<String> memberIds;
  final DateTime createdAt;

  StudySubject? get subject => SubjectCatalog.findById(subjectId);

  int get memberCount => memberIds.length;

  int get spotsRemaining =>
      (maxMembers - memberIds.length).clamp(0, maxMembers);

  bool get isFull => memberIds.length >= maxMembers;

  bool isMember(String? userId) =>
      userId != null && memberIds.contains(userId);

  bool isCreator(String? userId) =>
      userId != null && createdById == userId;

  String get classBadge =>
      sectionLabel.trim().isEmpty ? classLevel : '$classLevel • $sectionLabel';

  StudyCircle copyWith({
    String? name,
    String? subjectId,
    String? classLevel,
    String? sectionLabel,
    String? description,
    String? meetingSchedule,
    int? maxMembers,
    List<String>? memberIds,
  }) {
    return StudyCircle(
      id: id,
      name: name ?? this.name,
      subjectId: subjectId ?? this.subjectId,
      classLevel: classLevel ?? this.classLevel,
      sectionLabel: sectionLabel ?? this.sectionLabel,
      description: description ?? this.description,
      meetingSchedule: meetingSchedule ?? this.meetingSchedule,
      maxMembers: maxMembers ?? this.maxMembers,
      createdById: createdById,
      createdByName: createdByName,
      memberIds: memberIds ?? this.memberIds,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subjectId': subjectId,
        'classLevel': classLevel,
        'sectionLabel': sectionLabel,
        'description': description,
        'meetingSchedule': meetingSchedule,
        'maxMembers': maxMembers,
        'createdById': createdById,
        'createdByName': createdByName,
        'memberIds': memberIds,
        'createdAt': createdAt.toIso8601String(),
      };

  factory StudyCircle.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['memberIds'];
    return StudyCircle(
      id: json['id'] as String,
      name: json['name'] as String,
      subjectId: json['subjectId'] as String,
      classLevel: json['classLevel'] as String,
      sectionLabel: (json['sectionLabel'] as String?) ?? '',
      description: json['description'] as String,
      meetingSchedule: json['meetingSchedule'] as String,
      maxMembers: (json['maxMembers'] as int?) ?? 12,
      createdById: json['createdById'] as String,
      createdByName: json['createdByName'] as String,
      memberIds: rawMembers is List
          ? rawMembers.whereType<String>().toList()
          : const [],
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
