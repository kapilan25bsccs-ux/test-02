import 'package:material_ui/material_ui.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Categories of daily study activities.
enum ActivityType {
  reading('Reading', Icons.menu_book_rounded, Color(0xFF4F46E5)),
  practice('Practice', Icons.code_rounded, Color(0xFF0D9488)),
  notes('Notes', Icons.edit_note_rounded, Color(0xFF0284C7)),
  quiz('Quiz', Icons.quiz_rounded, Color(0xFF7C3AED)),
  groupStudy('Group Study', Icons.groups_rounded, Color(0xFFD97706)),
  revision('Revision', Icons.replay_rounded, Color(0xFFE11D48));

  const ActivityType(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static ActivityType fromName(String? value) {
    for (final type in ActivityType.values) {
      if (type.name == value) return type;
    }
    return ActivityType.practice;
  }
}

/// Stable `YYYY-MM-DD` date key for indexing daily study activities.
String dateKeyFor(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}

/// Represents a scheduled daily study activity linked to a [StudySubject].
class DailyActivity {
  const DailyActivity({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.dateKey,
    required this.startHour,
    required this.startMinute,
    required this.durationMinutes,
    required this.type,
    this.notes = '',
    this.isCompleted = false,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String subjectId;
  final String dateKey;
  final int startHour;
  final int startMinute;
  final int durationMinutes;
  final ActivityType type;
  final String notes;
  final bool isCompleted;
  final DateTime createdAt;

  StudySubject? get subject => SubjectCatalog.findById(subjectId);

  int get sortMinutes => startHour * 60 + startMinute;

  String get timeLabel {
    final hour12 = startHour % 12 == 0 ? 12 : startHour % 12;
    final minute = startMinute.toString().padLeft(2, '0');
    final suffix = startHour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $suffix';
  }

  String get durationLabel {
    if (durationMinutes < 60) return '${durationMinutes}m';
    final hours = durationMinutes ~/ 60;
    final mins = durationMinutes % 60;
    return mins == 0 ? '${hours}h' : '${hours}h ${mins}m';
  }

  DailyActivity copyWith({
    String? title,
    String? subjectId,
    String? dateKey,
    int? startHour,
    int? startMinute,
    int? durationMinutes,
    ActivityType? type,
    String? notes,
    bool? isCompleted,
  }) {
    return DailyActivity(
      id: id,
      title: title ?? this.title,
      subjectId: subjectId ?? this.subjectId,
      dateKey: dateKey ?? this.dateKey,
      startHour: startHour ?? this.startHour,
      startMinute: startMinute ?? this.startMinute,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      type: type ?? this.type,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subjectId': subjectId,
        'dateKey': dateKey,
        'startHour': startHour,
        'startMinute': startMinute,
        'durationMinutes': durationMinutes,
        'type': type.name,
        'notes': notes,
        'isCompleted': isCompleted,
        'createdAt': createdAt.toIso8601String(),
      };

  factory DailyActivity.fromJson(Map<String, dynamic> json) {
    return DailyActivity(
      id: json['id'] as String,
      title: json['title'] as String,
      subjectId: json['subjectId'] as String,
      dateKey: json['dateKey'] as String,
      startHour: (json['startHour'] as int?) ?? 9,
      startMinute: (json['startMinute'] as int?) ?? 0,
      durationMinutes: (json['durationMinutes'] as int?) ?? 30,
      type: ActivityType.fromName(json['type'] as String?),
      notes: (json['notes'] as String?) ?? '',
      isCompleted: (json['isCompleted'] as bool?) ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
