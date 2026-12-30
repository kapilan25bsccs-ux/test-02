import 'package:flutter_riverpod/flutter_riverpod.dart';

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
