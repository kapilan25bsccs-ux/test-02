import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/daily_study/data/daily_activity_repository.dart';
import 'package:study_circle/features/planner/data/goals_repository.dart';
import 'package:study_circle/features/progress/domain/models/progress_entry.dart';
import 'package:study_circle/features/progress/presentation/screens/progress_tracker_screen.dart';
import 'package:study_circle/features/quiz/data/quiz_repository.dart';
import 'package:study_circle/features/sessions/data/sessions_repository.dart';

void main() {
  test('ProgressSnapshot aggregates goals, activities, quizzes, and sessions',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    final goals = GoalsRepository(storage).loadGoals();
    final activities = DailyActivityRepository(storage).loadActivities();
    final quizRepo = QuizRepository(storage);
    final attempts = await quizRepo.recordAttempt(
      quizId: 'quiz_uiux_principles',
      score: 3,
      totalQuestions: 3,
      chosenAnswers: [2, 2, 1],
    );
    final sessions = SessionsRepository(storage).loadSessions();

    final snapshot = ProgressSnapshot.build(
      goals: goals,
      activities: activities,
      quizAttempts: attempts,
      quizzes: quizRepo.getQuizzes(),
      sessions: sessions,
      currentUserId: null,
    );

    expect(snapshot.completedGoals, 1);
    expect(snapshot.totalGoals, 4);
    expect(snapshot.completedActivities, 1);
    expect(snapshot.quizAttemptCount, 1);
    expect(snapshot.avgQuizAccuracyPercent, 100);
    expect(snapshot.attendedSessionsCount, 1);
    expect(snapshot.totalMinutesLogged, 105); // 45m activity + 60m past session
    expect(snapshot.formattedStudyTime, '1h 45m');
    expect(snapshot.completedLog.length, 4);
    expect(snapshot.subjectSummaries, isNotEmpty);
  });

  testWidgets('ProgressTrackerScreen renders metrics and filters completed log',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await QuizRepository(LocalStorageService(prefs)).recordAttempt(
      quizId: 'quiz_uiux_principles',
      score: 2,
      totalQuestions: 3,
      chosenAnswers: [2, 0, 1],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: ProgressTrackerScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Learning Progress'), findsOneWidget);
    expect(find.text('4 Completed'), findsOneWidget);
    expect(find.text('Progress by Subject'), findsOneWidget);

    final scroll = find
        .descendant(
          of: find.byType(ProgressTrackerScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Completed History'),
      200,
      scrollable: scroll,
    );

    // Filter to Goal only.
    final goalChip = find.widgetWithText(ChoiceChip, 'Goal (1)');
    await tester.ensureVisible(goalChip);
    await tester.pumpAndSettle();
    await tester.tap(goalChip);
    await tester.pumpAndSettle();
    expect(find.text('Complete Flutter architecture chapters'), findsOneWidget);
    expect(find.text('Revise BFS & DFS templates'), findsNothing);

    // Filter to Quiz only.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Quiz (1)'));
    await tester.pumpAndSettle();
    expect(find.text('UI/UX & Accessibility Principles'), findsOneWidget);
    expect(find.text('2/3 (67%)'), findsOneWidget);
  });
}
