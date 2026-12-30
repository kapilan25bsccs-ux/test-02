import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/quiz/data/quiz_repository.dart';
import 'package:study_circle/features/quiz/presentation/screens/quiz_hub_screen.dart';
import 'package:study_circle/features/quiz/presentation/screens/quiz_play_screen.dart';
import 'package:study_circle/features/quiz/presentation/screens/quiz_results_screen.dart';

void main() {
  group('QuizRepository', () {
    late SharedPreferences prefs;
    late QuizRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = QuizRepository(LocalStorageService(prefs));
    });

    test('provides curated multiple-choice quizzes across subjects', () {
      final quizzes = repo.getQuizzes();
      expect(quizzes.length, greaterThanOrEqualTo(5));
      for (final quiz in quizzes) {
        expect(quiz.questions, isNotEmpty);
        for (final q in quiz.questions) {
          expect(q.options.length, greaterThanOrEqualTo(3));
          expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
          expect(q.explanation, isNotEmpty);
        }
      }
    });

    test('records and persists quiz attempt scores and chosen answers',
        () async {
      final updated = await repo.recordAttempt(
        quizId: 'quiz_uiux_principles',
        score: 2,
        totalQuestions: 3,
        chosenAnswers: [2, 0, 1],
      );
      expect(updated.length, 1);
      expect(updated.first.percent, 67);
      expect(updated.first.incorrectCount, 1);
      expect(updated.first.chosenAnswers, [2, 0, 1]);

      final reloaded = repo.loadAttempts();
      expect(reloaded.length, 1);
      expect(reloaded.first.score, 2);
      expect(reloaded.first.chosenAnswers, [2, 0, 1]);
    });
  });

  testWidgets('QuizHubScreen filters quizzes by difficulty and subject', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: QuizHubScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Interactive Quizzes'), findsOneWidget);
    expect(find.text('Graphs & Complexity Essentials'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Hard'));
    await tester.pumpAndSettle();
    expect(find.text('Mechanics & Wave Optics Challenge'), findsOneWidget);
    expect(find.text('Graphs & Complexity Essentials'), findsNothing);
  });

  testWidgets(
      'QuizPlayScreen submits quiz and displays scores and correct answers',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(
          home: QuizPlayScreen(quizId: 'quiz_uiux_principles'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final playScroll = find
        .descendant(
          of: find.byType(QuizPlayScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    // Question 1: correct answer is '48×48 dp' (index 2)
    expect(find.text('Question 1 of 3'), findsOneWidget);
    await tester.tap(find.text('48×48 dp'));
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(playScroll).position.jumpTo(
          tester.state<ScrollableState>(playScroll).position.maxScrollExtent,
        );
    await tester.pumpAndSettle();
    expect(find.text('Correct!'), findsOneWidget);
    expect(find.text('Score: 1'), findsOneWidget);
    await tester.tap(find.text('Next Question'));
    await tester.pumpAndSettle();

    // Question 2: intentionally pick wrong answer '2.0:1' (index 0)
    expect(find.text('Question 2 of 3'), findsOneWidget);
    await tester.tap(find.text('2.0:1'));
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(playScroll).position.jumpTo(
          tester.state<ScrollableState>(playScroll).position.maxScrollExtent,
        );
    await tester.pumpAndSettle();
    expect(find.text('Not quite — here is why:'), findsOneWidget);
    expect(find.text('Score: 1'), findsOneWidget);
    await tester.tap(find.text('Next Question'));
    await tester.pumpAndSettle();

    // Question 3: correct answer (index 1)
    expect(find.text('Question 3 of 3'), findsOneWidget);
    await tester.tap(find.text('Color-blind users may miss color-only cues'));
    await tester.pumpAndSettle();
    expect(find.text('Score: 2'), findsOneWidget);
    await tester.tap(find.text('Submit Quiz'));
    await tester.pumpAndSettle();

    // Verify Results Screen hero score, breakdown, and New Best badge.
    expect(find.text('Quiz Results'), findsOneWidget);
    expect(find.text('New Best Score!'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('67% accuracy'), findsOneWidget);

    // Filter review to Incorrect answers and verify both chosen and correct shown.
    final resultsScroll = find
        .descendant(
          of: find.byType(QuizResultsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.widgetWithText(ChoiceChip, 'Incorrect (1)'),
      200,
      scrollable: resultsScroll,
    );
    await tester.ensureVisible(
      find.widgetWithText(ChoiceChip, 'Incorrect (1)'),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Incorrect (1)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Correct answer: 4.5:1'),
      200,
      scrollable: resultsScroll,
    );
    expect(find.text('Your answer: 2.0:1'), findsOneWidget);
    expect(find.text('Correct answer: 4.5:1'), findsOneWidget);

    // Confirm persistence includes chosenAnswers.
    final repo = QuizRepository(LocalStorageService(prefs));
    expect(repo.loadAttempts().length, 1);
    expect(repo.loadAttempts().first.score, 2);
    expect(repo.loadAttempts().first.chosenAnswers, [2, 0, 1]);
  });
}
