import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Preview item for a study circle displayed on the Home screen.
class CirclePreview {
  const CirclePreview({
    required this.title,
    required this.subject,
    required this.members,
    required this.nextSession,
    required this.accentColor,
    required this.icon,
  });

  final String title;
  final String subject;
  final int members;
  final String nextSession;
  final Color accentColor;
  final IconData icon;
}

/// Interactive task item shown in Today's Study Plan on the Home screen.
class StudyTaskItem {
  const StudyTaskItem({
    required this.id,
    required this.title,
    required this.course,
    required this.durationLabel,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final String course;
  final String durationLabel;
  final bool isCompleted;

  StudyTaskItem copyWith({bool? isCompleted}) {
    return StudyTaskItem(
      id: id,
      title: title,
      course: course,
      durationLabel: durationLabel,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Holds interactive dashboard tasks so Home progress updates live.
class TodayTasksNotifier extends Notifier<List<StudyTaskItem>> {
  @override
  List<StudyTaskItem> build() {
    return const [
      StudyTaskItem(
        id: 't1',
        title: 'Review graph traversal notes',
        course: 'Algorithms',
        durationLabel: '30m',
        isCompleted: true,
      ),
      StudyTaskItem(
        id: 't2',
        title: 'Complete matrix practice set',
        course: 'Linear Algebra',
        durationLabel: '45m',
      ),
      StudyTaskItem(
        id: 't3',
        title: 'Outline group project slides',
        course: 'UI Design',
        durationLabel: '25m',
      ),
    ];
  }

  void toggleTask(String id) {
    state = [
      for (final task in state)
        if (task.id == id)
          task.copyWith(isCompleted: !task.isCompleted)
        else
          task,
    ];
  }
}

final todayTasksProvider =
    NotifierProvider<TodayTasksNotifier, List<StudyTaskItem>>(
  TodayTasksNotifier.new,
);

/// Sample circles displayed in the Home preview carousel.
final homeCirclePreviewsProvider = Provider<List<CirclePreview>>((ref) {
  return const [
    CirclePreview(
      title: 'Algorithms & DS',
      subject: 'Computer Science',
      members: 8,
      nextSession: 'Today, 6:00 PM',
      accentColor: Color(0xFF4F46E5),
      icon: Icons.account_tree_rounded,
    ),
    CirclePreview(
      title: 'Linear Algebra Lab',
      subject: 'Mathematics',
      members: 5,
      nextSession: 'Tomorrow, 4:30 PM',
      accentColor: Color(0xFF0D9488),
      icon: Icons.functions_rounded,
    ),
    CirclePreview(
      title: 'UI/UX Design Jam',
      subject: 'Design',
      members: 6,
      nextSession: 'Fri, 5:00 PM',
      accentColor: Color(0xFFD97706),
      icon: Icons.palette_rounded,
    ),
  ];
});
