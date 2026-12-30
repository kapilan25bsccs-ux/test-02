import 'package:material_ui/material_ui.dart';
import 'package:study_circle/features/daily_study/domain/models/daily_activity.dart';
import 'package:study_circle/features/planner/domain/models/weekly_goal.dart';
import 'package:study_circle/features/quiz/domain/models/study_quiz.dart';
import 'package:study_circle/features/sessions/domain/models/group_session.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Category of a completed learning record shown in the Progress Tracker feed.
enum CompletedItemKind {
  goal('Goal', Icons.flag_rounded, Color(0xFF059669)),
  activity('Activity', Icons.task_alt_rounded, Color(0xFF0D9488)),
  quiz('Quiz', Icons.quiz_rounded, Color(0xFF7C3AED)),
  session('Session', Icons.event_available_rounded, Color(0xFFD97706));

  const CompletedItemKind(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

/// Unified entry representing a completed goal, activity, quiz, or attended session.
class CompletedLogItem {
  const CompletedLogItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.subjectId,
    required this.completedAt,
    required this.targetRoute,
  });

  final String id;
  final CompletedItemKind kind;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final String? subjectId;
  final DateTime completedAt;
  final String targetRoute;

  StudySubject? get subject =>
      subjectId == null ? null : SubjectCatalog.findById(subjectId!);
}

/// Per-subject completion summary aggregating goals, activities, and quizzes.
class SubjectProgressSummary {
  const SubjectProgressSummary({
    required this.subject,
    required this.completedCount,
    required this.totalCount,
    required this.minutesLogged,
  });

  final StudySubject subject;
  final int completedCount;
  final int totalCount;
  final int minutesLogged;

  double get progress =>
      totalCount <= 0 ? 0.0 : (completedCount / totalCount).clamp(0.0, 1.0);

  int get percent => (progress * 100).round();
}

/// Aggregates real learning state across goals, activities, quizzes, and sessions.
class ProgressSnapshot {
  const ProgressSnapshot({
    required this.completedGoals,
    required this.totalGoals,
    required this.completedActivities,
    required this.totalActivities,
    required this.totalMinutesLogged,
    required this.quizAttemptCount,
    required this.avgQuizAccuracyPercent,
    required this.attendedSessionsCount,
    required this.subjectSummaries,
    required this.completedLog,
  });

  final int completedGoals;
  final int totalGoals;
  final int completedActivities;
  final int totalActivities;
  final int totalMinutesLogged;
  final int quizAttemptCount;
  final int? avgQuizAccuracyPercent;
  final int attendedSessionsCount;
  final List<SubjectProgressSummary> subjectSummaries;
  final List<CompletedLogItem> completedLog;

  int get totalCompletedItems => completedLog.length;

  int get totalTrackedItems =>
      totalGoals + totalActivities + quizAttemptCount + attendedSessionsCount;

  double get overallProgress {
    final trackable = totalGoals + totalActivities;
    if (trackable == 0) return totalCompletedItems > 0 ? 1.0 : 0.0;
    return ((completedGoals + completedActivities) / trackable).clamp(0.0, 1.0);
  }

  String get formattedStudyTime {
    if (totalMinutesLogged < 60) return '${totalMinutesLogged}m';
    final h = totalMinutesLogged ~/ 60;
    final m = totalMinutesLogged % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  static ProgressSnapshot build({
    required List<WeeklyGoal> goals,
    required List<DailyActivity> activities,
    required List<QuizAttempt> quizAttempts,
    required List<StudyQuiz> quizzes,
    required List<GroupSession> sessions,
    required String? currentUserId,
  }) {
    final quizMap = {for (final q in quizzes) q.id: q};

    final completedGoalsList = goals.where((g) => g.isCompleted).toList();
    final completedActivitiesList =
        activities.where((a) => a.isCompleted).toList();
    final attendedPastSessions = sessions
        .where(
          (s) =>
              s.isPast &&
              (currentUserId == null || s.isAttending(currentUserId)),
        )
        .toList();

    var minutesLogged = completedActivitiesList.fold<int>(
      0,
      (sum, a) => sum + a.durationMinutes,
    );
    minutesLogged += attendedPastSessions.fold<int>(
      0,
      (sum, s) => sum + s.durationMinutes,
    );

    final avgQuiz = quizAttempts.isEmpty
        ? null
        : (quizAttempts.fold<double>(0, (sum, a) => sum + a.accuracy) /
                quizAttempts.length *
                100)
            .round();

    // Build per-subject breakdown.
    final completedBySubject = <String, int>{};
    final totalBySubject = <String, int>{};
    final minutesBySubject = <String, int>{};

    void bumpTotal(String id, {required bool isDone, int mins = 0}) {
      totalBySubject[id] = (totalBySubject[id] ?? 0) + 1;
      if (isDone) {
        completedBySubject[id] = (completedBySubject[id] ?? 0) + 1;
      }
      if (mins > 0) {
        minutesBySubject[id] = (minutesBySubject[id] ?? 0) + mins;
      }
    }

    for (final g in goals) {
      bumpTotal(g.subjectId, isDone: g.isCompleted);
    }
    for (final a in activities) {
      bumpTotal(
        a.subjectId,
        isDone: a.isCompleted,
        mins: a.isCompleted ? a.durationMinutes : 0,
      );
    }
    for (final attempt in quizAttempts) {
      final quiz = quizMap[attempt.quizId];
      if (quiz != null) {
        bumpTotal(quiz.subjectId, isDone: true);
      }
    }

    final summaries = <SubjectProgressSummary>[];
    for (final subject in SubjectCatalog.all) {
      final total = totalBySubject[subject.id] ?? 0;
      if (total == 0) continue;
      summaries.add(
        SubjectProgressSummary(
          subject: subject,
          completedCount: completedBySubject[subject.id] ?? 0,
          totalCount: total,
          minutesLogged: minutesBySubject[subject.id] ?? 0,
        ),
      );
    }
    summaries.sort((a, b) => b.completedCount.compareTo(a.completedCount));

    // Build unified chronological completed log.
    final log = <CompletedLogItem>[];

    for (final g in completedGoalsList) {
      log.add(
        CompletedLogItem(
          id: 'goal_${g.id}',
          kind: CompletedItemKind.goal,
          title: g.title,
          subtitle: g.subject?.name ?? g.subjectId,
          badgeLabel: g.progressLabel,
          subjectId: g.subjectId,
          completedAt: g.updatedAt,
          targetRoute: '/planner',
        ),
      );
    }

    for (final a in completedActivitiesList) {
      log.add(
        CompletedLogItem(
          id: 'act_${a.id}',
          kind: CompletedItemKind.activity,
          title: a.title,
          subtitle: '${a.subject?.name ?? a.subjectId} • ${a.type.label}',
          badgeLabel: a.durationLabel,
          subjectId: a.subjectId,
          completedAt: a.createdAt,
          targetRoute: '/daily-study',
        ),
      );
    }

    for (final attempt in quizAttempts) {
      final quiz = quizMap[attempt.quizId];
      log.add(
        CompletedLogItem(
          id: 'quiz_${attempt.quizId}_${attempt.completedAt.millisecondsSinceEpoch}',
          kind: CompletedItemKind.quiz,
          title: quiz?.title ?? 'Quiz Completed',
          subtitle: quiz?.subject?.name ?? 'Interactive Quiz',
          badgeLabel: '${attempt.score}/${attempt.totalQuestions} (${attempt.percent}%)',
          subjectId: quiz?.subjectId,
          completedAt: attempt.completedAt,
          targetRoute: '/quizzes/${attempt.quizId}/results',
        ),
      );
    }

    for (final s in attendedPastSessions) {
      log.add(
        CompletedLogItem(
          id: 'ses_${s.id}',
          kind: CompletedItemKind.session,
          title: s.title,
          subtitle: s.locationOrLink,
          badgeLabel: s.durationLabel,
          subjectId: null,
          completedAt: s.endsAt,
          targetRoute: '/sessions/${s.id}',
        ),
      );
    }

    log.sort((a, b) => b.completedAt.compareTo(a.completedAt));

    return ProgressSnapshot(
      completedGoals: completedGoalsList.length,
      totalGoals: goals.length,
      completedActivities: completedActivitiesList.length,
      totalActivities: activities.length,
      totalMinutesLogged: minutesLogged,
      quizAttemptCount: quizAttempts.length,
      avgQuizAccuracyPercent: avgQuiz,
      attendedSessionsCount: attendedPastSessions.length,
      subjectSummaries: summaries,
      completedLog: log,
    );
  }
}
