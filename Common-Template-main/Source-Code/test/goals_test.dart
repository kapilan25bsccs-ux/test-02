import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/planner/data/goals_repository.dart';
import 'package:study_circle/features/planner/domain/models/weekly_goal.dart';
import 'package:study_circle/features/planner/presentation/screens/planner_screen.dart';
import 'package:study_circle/features/planner/presentation/widgets/weekly_goal_card.dart';

void main() {
  group('GoalsRepository', () {
    late SharedPreferences prefs;
    late GoalsRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = GoalsRepository(LocalStorageService(prefs));
    });

    test('loads seeded weekly goals for the current week', () {
      final goals = repo.loadGoals();
      final thisWeek = weekKeyFor(DateTime.now());
      expect(goals.length, greaterThanOrEqualTo(3));
      expect(goals.every((g) => g.weekKey == thisWeek), isTrue);
    });

    test('adds, edits, tracks progress, completes, and deletes a goal',
        () async {
      final thisWeek = weekKeyFor(DateTime.now());
      await repo.addGoal(
        title: 'Finish OS lab sheet',
        subjectId: 'algorithms',
        weekKey: thisWeek,
        targetValue: 4,
        unit: GoalUnit.chapters,
      );

      final added =
          repo.loadGoals().firstWhere((g) => g.title == 'Finish OS lab sheet');
      expect(added.completedValue, 0);

      await repo.adjustProgress(id: added.id, delta: 2);
      expect(
        repo.loadGoals().firstWhere((g) => g.id == added.id).completedValue,
        2,
      );

      await repo.updateGoal(
        id: added.id,
        title: 'Finish OS lab & viva',
        subjectId: 'algorithms',
        targetValue: 5,
        completedValue: 3,
        unit: GoalUnit.sessions,
      );
      final edited = repo.loadGoals().firstWhere((g) => g.id == added.id);
      expect(edited.title, 'Finish OS lab & viva');
      expect(edited.targetValue, 5);
      expect(edited.completedValue, 3);
      expect(edited.unit, GoalUnit.sessions);

      await repo.toggleComplete(added.id);
      expect(
        repo.loadGoals().firstWhere((g) => g.id == added.id).isCompleted,
        isTrue,
      );

      await repo.deleteGoal(added.id);
      expect(repo.loadGoals().any((g) => g.id == added.id), isFalse);
    });
  });

  testWidgets('PlannerScreen tracks +1 progress, filters, adds, and edits goals',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: PlannerScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Weekly Study Goals'), findsOneWidget);
    expect(find.text('1 of 4 goals completed'), findsOneWidget);

    // Track progress (+1) on the first goal card.
    final mathCard =
        find.widgetWithText(WeeklyGoalCard, 'Linear Algebra deep study');
    final plannerScroll = find
        .descendant(
          of: find.byType(PlannerScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(mathCard, 200, scrollable: plannerScroll);
    await tester.ensureVisible(mathCard);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: mathCard, matching: find.text('+1')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: mathCard, matching: find.text('5 / 6 Hours')),
      findsOneWidget,
    );

    // Edit that goal via the edit icon button.
    await tester.tap(find.descendant(of: mathCard, matching: find.byTooltip('Edit goal')));
    await tester.pumpAndSettle();
    expect(find.text('Edit Weekly Goal'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Goal Title'),
      'Linear Algebra Mastery',
    );
    await tester.ensureVisible(find.text('Save Changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(find.text('Linear Algebra Mastery'), findsOneWidget);

    // Filter to Completed.
    tester.state<ScrollableState>(plannerScroll).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Completed (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Complete Flutter architecture chapters'), findsOneWidget);
    expect(find.text('Linear Algebra Mastery'), findsNothing);

    // Open Add Goal modal and create a new goal.
    await tester.tap(find.text('Add Goal'));
    await tester.pumpAndSettle();
    expect(find.text('Add Weekly Goal'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Goal Title'),
      'Review SQL Indexing',
    );
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Add Goal'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add Goal'));
    await tester.pumpAndSettle();

    // Switch back to All and confirm new goal is present.
    await tester.tap(find.widgetWithText(ChoiceChip, 'All (5)'));
    await tester.pumpAndSettle();
    expect(find.text('Review SQL Indexing'), findsOneWidget);
  });
}
