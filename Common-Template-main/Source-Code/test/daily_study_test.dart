import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/daily_study/data/daily_activity_repository.dart';
import 'package:study_circle/features/daily_study/domain/models/daily_activity.dart';
import 'package:study_circle/features/daily_study/presentation/screens/daily_study_screen.dart';

void main() {
  group('DailyActivityRepository', () {
    late SharedPreferences prefs;
    late DailyActivityRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = DailyActivityRepository(LocalStorageService(prefs));
    });

    test('loads seeded daily study activities for today', () {
      final activities = repo.loadActivities();
      final today = dateKeyFor(DateTime.now());
      expect(activities.any((a) => a.dateKey == today), isTrue);
    });

    test('adds, edits, toggles, deletes, and sorts by time', () async {
      final today = dateKeyFor(DateTime.now());
      await repo.addActivity(
        title: 'Early morning reading',
        subjectId: 'physics',
        dateKey: today,
        startHour: 7,
        startMinute: 30,
        durationMinutes: 30,
        type: ActivityType.reading,
      );

      final added = repo
          .loadActivities()
          .firstWhere((a) => a.title == 'Early morning reading');
      expect(added.timeLabel, '7:30 AM');
      expect(repo.loadActivities().first.id, added.id);

      await repo.toggleCompleted(added.id);
      expect(
        repo.loadActivities().firstWhere((a) => a.id == added.id).isCompleted,
        isTrue,
      );

      await repo.updateActivity(
        id: added.id,
        title: 'Updated physics reading',
        subjectId: 'physics',
        startHour: 8,
        startMinute: 0,
        durationMinutes: 45,
        type: ActivityType.revision,
      );
      final edited = repo.loadActivities().firstWhere((a) => a.id == added.id);
      expect(edited.title, 'Updated physics reading');
      expect(edited.timeLabel, '8:00 AM');
      expect(edited.durationMinutes, 45);

      await repo.deleteActivity(added.id);
      expect(repo.loadActivities().any((a) => a.id == added.id), isFalse);
    });
  });

  testWidgets('DailyStudyScreen displays subjects, toggles view, and adds activity',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: DailyStudyScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily Study'), findsOneWidget);
    expect(find.text("Day's Study Plan"), findsOneWidget);
    expect(find.text('1 of 4 activities done • 3 subjects'), findsOneWidget);

    // Switch to By Subject view.
    await tester.tap(find.text('By Subject'));
    await tester.pumpAndSettle();
    expect(find.text('Revise BFS & DFS templates'), findsOneWidget);

    // Add a new daily study activity.
    await tester.tap(find.text('Add Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Add Daily Activity'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Activity Title'),
      'Practice SQL joins',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    final sheetScroll = find
        .descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(sheetScroll, const Offset(0, -400));
    await tester.pumpAndSettle();
    final addBtn = find.widgetWithText(FilledButton, 'Add Activity');
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    expect(find.text('Add Daily Activity'), findsNothing);
    expect(find.text('Practice SQL joins'), findsOneWidget);
  });
}
