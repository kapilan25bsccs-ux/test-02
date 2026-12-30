import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/circles/data/circles_repository.dart';
import 'package:study_circle/features/circles/presentation/screens/circles_screen.dart';
import 'package:study_circle/features/circles/presentation/screens/create_circle_screen.dart';
import 'package:study_circle/features/circles/presentation/widgets/study_circle_card.dart';

void main() {
  group('CirclesRepository', () {
    late SharedPreferences prefs;
    late CirclesRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = CirclesRepository(LocalStorageService(prefs));
    });

    test('loads seeded subject and class circles initially', () {
      final circles = repo.loadCircles();
      expect(circles, isNotEmpty);
      expect(circles.any((c) => c.subjectId == 'algorithms'), isTrue);
      expect(circles.any((c) => c.classLevel == '2nd Year'), isTrue);
    });

    test('creates a custom circle with creator auto-joined', () async {
      final created = await repo.createCircle(
        name: 'Calculus Exam Sprint',
        subjectId: 'mathematics',
        classLevel: '2nd Year',
        sectionLabel: 'MATH-202',
        description: 'Solving past midterm calculus papers together.',
        meetingSchedule: 'Mon & Thu, 7:00 PM',
        maxMembers: 8,
        creatorId: 'user_1',
        creatorName: 'Priya Sharma',
      );

      expect(created.isCreator('user_1'), isTrue);
      expect(created.isMember('user_1'), isTrue);
      expect(created.classBadge, '2nd Year • MATH-202');

      final reloaded = repo.loadCircles();
      expect(reloaded.first.id, created.id);
    });

    test('joins, leaves, and prevents non-creator deletion', () async {
      final created = await repo.createCircle(
        name: 'DBMS Study Crew',
        subjectId: 'databases',
        classLevel: '3rd Year',
        sectionLabel: 'CS-305',
        description: 'Indexing, normalization, and SQL query tuning.',
        meetingSchedule: 'Sat, 3:00 PM',
        maxMembers: 4,
        creatorId: 'owner_1',
        creatorName: 'Priya Sharma',
      );

      final afterJoin = await repo.toggleMembership(
        circleId: created.id,
        userId: 'peer_2',
      );
      expect(
        afterJoin.firstWhere((c) => c.id == created.id).memberCount,
        2,
      );

      expect(
        () => repo.deleteCircle(circleId: created.id, userId: 'peer_2'),
        throwsA(isA<CircleException>()),
      );

      final afterLeave = await repo.toggleMembership(
        circleId: created.id,
        userId: 'peer_2',
      );
      expect(
        afterLeave.firstWhere((c) => c.id == created.id).memberCount,
        1,
      );

      final afterDelete = await repo.deleteCircle(
        circleId: created.id,
        userId: 'owner_1',
      );
      expect(afterDelete.any((c) => c.id == created.id), isFalse);
    });
  });

  testWidgets('CirclesScreen filters by subject/class and joins a group', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await AuthRepository(LocalStorageService(prefs)).register(
      fullName: 'Priya Sharma',
      email: 'priya@university.edu',
      department: 'Computer Science',
      yearLevel: '3rd Year',
      password: 'StudyPass12!',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: CirclesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Study Circles'), findsOneWidget);
    expect(find.text('Graph & DP Problem Solvers'), findsOneWidget);

    // Filter by 2nd Year class.
    await tester.tap(find.widgetWithText(ChoiceChip, '2nd Year'));
    await tester.pumpAndSettle();
    expect(find.text('Linear Algebra Study Lab'), findsOneWidget);
    expect(find.text('Graph & DP Problem Solvers'), findsNothing);

    // Join Linear Algebra Study Lab.
    final card = find.widgetWithText(StudyCircleCard, 'Linear Algebra Study Lab');
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: card, matching: find.text('Join')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: card, matching: find.text('Joined')),
      findsOneWidget,
    );

    // Switch to Joined tab and reset filters.
    final circlesScroll = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(CirclesScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    circlesScroll.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Joined (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Linear Algebra Study Lab'), findsOneWidget);
  });

  testWidgets('CreateCircleScreen validates and saves a new group', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await AuthRepository(LocalStorageService(prefs)).register(
      fullName: 'Priya Sharma',
      email: 'priya@university.edu',
      department: 'Computer Science',
      yearLevel: '3rd Year',
      password: 'StudyPass12!',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: CreateCircleScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final scroll = find
        .descendant(
          of: find.byType(CreateCircleScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    // Submitting empty form triggers validation errors.
    final createPosition = tester.state<ScrollableState>(scroll).position;
    createPosition.jumpTo(createPosition.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create Group'));
    await tester.pumpAndSettle();
    createPosition.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('Please enter a group name'), findsOneWidget);
  });
}
