import 'package:material_ui/material_ui.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Units used to measure progress toward a [WeeklyGoal].
enum GoalUnit {
  hours('Hours', Icons.schedule_rounded),
  sessions('Sessions', Icons.timer_rounded),
  chapters('Chapters', Icons.menu_book_rounded),
  problems('Problems', Icons.functions_rounded),
  quizzes('Quizzes', Icons.quiz_rounded);

  const GoalUnit(this.label, this.icon);

  final String label;
  final IconData icon;

  static GoalUnit fromName(String? value) {
    for (final unit in GoalUnit.values) {
      if (unit.name == value) return unit;
    }
    return GoalUnit.hours;
  }
}

/// Normalizes any date to the Monday (00:00:00) of its week.
DateTime weekStartFor(DateTime date) {
  final dayOnly = DateTime(date.year, date.month, date.day);
  final daysSinceMonday = dayOnly.weekday - DateTime.monday;
  return dayOnly.subtract(Duration(days: daysSinceMonday));
}

/// Stable string key (`YYYY-MM-DD`) identifying a week's Monday.
String weekKeyFor(DateTime date) {
  final start = weekStartFor(date);
  final m = start.month.toString().padLeft(2, '0');
  final d = start.day.toString().padLeft(2, '0');
  return '${start.year}-$m-$d';
}

/// Represents a student's measurable weekly study goal.
class WeeklyGoal {
  const WeeklyGoal({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.weekKey,
    required this.targetValue,
    required this.completedValue,
    required this.unit,
    this.notes = '',
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String subjectId;
  final String weekKey;
  final int targetValue;
  final int completedValue;
  final GoalUnit unit;
  final String notes;
  final DateTime updatedAt;

  StudySubject? get subject => SubjectCatalog.findById(subjectId);

  bool get isCompleted => targetValue > 0 && completedValue >= targetValue;

  double get progress => targetValue <= 0
      ? 0.0
      : (completedValue / targetValue).clamp(0.0, 1.0);

  int get percent => (progress * 100).round();

  String get progressLabel => '$completedValue / $targetValue ${unit.label}';

  WeeklyGoal copyWith({
    String? title,
    String? subjectId,
    String? weekKey,
    int? targetValue,
    int? completedValue,
    GoalUnit? unit,
    String? notes,
    DateTime? updatedAt,
  }) {
    return WeeklyGoal(
      id: id,
      title: title ?? this.title,
      subjectId: subjectId ?? this.subjectId,
      weekKey: weekKey ?? this.weekKey,
      targetValue: targetValue ?? this.targetValue,
      completedValue: completedValue ?? this.completedValue,
      unit: unit ?? this.unit,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subjectId': subjectId,
        'weekKey': weekKey,
        'targetValue': targetValue,
        'completedValue': completedValue,
        'unit': unit.name,
        'notes': notes,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory WeeklyGoal.fromJson(Map<String, dynamic> json) {
    return WeeklyGoal(
      id: json['id'] as String,
      title: json['title'] as String,
      subjectId: json['subjectId'] as String,
      weekKey: json['weekKey'] as String,
      targetValue: (json['targetValue'] as int?) ?? 1,
      completedValue: (json['completedValue'] as int?) ?? 0,
      unit: GoalUnit.fromName(json['unit'] as String?),
      notes: (json['notes'] as String?) ?? '',
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
