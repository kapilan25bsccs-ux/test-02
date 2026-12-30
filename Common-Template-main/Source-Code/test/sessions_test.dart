import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/sessions/data/sessions_repository.dart';
import 'package:study_circle/features/sessions/presentation/screens/group_sessions_screen.dart';
import 'package:study_circle/features/sessions/presentation/screens/session_detail_screen.dart';

void main() {
  group('SessionsRepository', () {
    late SharedPreferences prefs;
    late SessionsRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = SessionsRepository(LocalStorageService(prefs));
    });

    test('loads seeded upcoming and past sessions', () {
      final sessions = repo.loadSessions();
      expect(sessions.any((s) => !s.isPast), isTrue);
      expect(sessions.any((s) => s.isPast), isTrue);
    });

    test('creates, RSVPs, edits, and enforces host-only cancellation', () async {
      final when = DateTime.now().add(const Duration(days: 3));
      await repo.createSession(
        circleId: 'seed_algo_cs3',
        title: 'Dynamic Programming Bootcamp',
        description: 'Solving knapsack and LIS problems together.',
        scheduledAt: when,
        durationMinutes: 90,
        locationOrLink: 'Room 302',
        creatorId: 'u_priya',
        creatorName: 'Priya Sharma',
      );

      final created = repo
          .loadSessions()
          .firstWhere((s) => s.title == 'Dynamic Programming Bootcamp');
      expect(created.isAttending('u_priya'), isTrue);
      expect(created.durationLabel, '1h 30m');

      await repo.toggleRsvp(sessionId: created.id, userId: 'u_peer');
      expect(
        repo
            .loadSessions()
            .firstWhere((s) => s.id == created.id)
            .attendeeCount,
        2,
      );

      expect(
        () => repo.deleteSession(sessionId: created.id, userId: 'u_peer'),
        throwsA(isA<SessionException>()),
      );

      await repo.updateSession(
        id: created.id,
        circleId: 'seed_algo_cs3',
        title: 'DP & Greedy Bootcamp',
        description: 'Updated agenda.',
        scheduledAt: when.add(const Duration(hours: 1)),
        durationMinutes: 60,
        locationOrLink: 'Google Meet',
        userId: 'u_priya',
      );
      final updated = repo.loadSessions().firstWhere((s) => s.id == created.id);
      expect(updated.title, 'DP & Greedy Bootcamp');
      expect(updated.locationOrLink, 'Google Meet');

      await repo.deleteSession(sessionId: created.id, userId: 'u_priya');
      expect(repo.loadSessions().any((s) => s.id == created.id), isFalse);
    });

    test('persists session reminder toggle and lead time', () async {
      final updated = await repo.updateReminder(
        sessionId: 'seed_ses_2',
        enabled: true,
        minutesBefore: 60,
      );
      final target = updated.firstWhere((s) => s.id == 'seed_ses_2');
      expect(target.reminderEnabled, isTrue);
      expect(target.reminderMinutesBefore, 60);
      expect(target.reminderLabel, '1 hour before');

      final disabled = await repo.updateReminder(
        sessionId: 'seed_ses_2',
        enabled: false,
      );
      expect(
        disabled.firstWhere((s) => s.id == 'seed_ses_2').reminderEnabled,
        isFalse,
      );
    });
  });

  testWidgets('GroupSessionsScreen RSVPs, switches tabs, and schedules session',
      (WidgetTester tester) async {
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
        child: const MaterialApp(home: GroupSessionsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Group Sessions'), findsOneWidget);
    expect(find.text('Dijkstra & Shortest Paths Workshop'), findsOneWidget);

    // RSVP to first upcoming session.
    await tester.tap(find.text('RSVP').first);
    await tester.pumpAndSettle();
    expect(find.text('Going (1)'), findsOneWidget);

    // Switch to Past tab.
    await tester.tap(find.text('Past (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Riverpod 3 Migration Recap'), findsOneWidget);

    // Open Schedule Session sheet with date & time selection.
    await tester.tap(find.text('Schedule Session'));
    await tester.pumpAndSettle();
    expect(find.text('Date & Time'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_today_rounded), findsOneWidget);
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Session Title'),
      'Mock Interview Prep',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Location or Meeting Link'),
      'Seminar Hall A',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    final sheetScroll = find
        .descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.drag(sheetScroll, const Offset(0, -450));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Schedule Session'));
    await tester.pumpAndSettle();

    expect(find.text('Mock Interview Prep'), findsOneWidget);
    expect(find.text('Seminar Hall A'), findsOneWidget);
  });

  testWidgets('SessionDetailScreen shows details, reminders, and attendees', (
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
        child: const MaterialApp(
          home: SessionDetailScreen(sessionId: 'seed_ses_1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Session Details'), findsOneWidget);
    expect(find.text('Dijkstra & Shortest Paths Workshop'), findsOneWidget);
    expect(find.text('Reminder: 30 min before'), findsWidgets);
    expect(find.text('Session Reminder'), findsOneWidget);

    // Switch reminder lead time to 1 hour before.
    final hourChip = find.widgetWithText(ChoiceChip, '1 hour before');
    await tester.ensureVisible(hourChip);
    await tester.pumpAndSettle();
    await tester.tap(hourChip);
    await tester.pumpAndSettle();
    expect(find.text('Reminder: 1 hour before'), findsWidgets);

    // Scroll to Attendees section and RSVP.
    final detailScroll = find
        .descendant(
          of: find.byType(SessionDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Attendees Going'),
      200,
      scrollable: detailScroll,
    );
    expect(find.text('Aarav Mehta'), findsWidgets);

    ScaffoldMessenger.of(tester.element(find.byType(SessionDetailScreen)))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'RSVP'));
    await tester.pumpAndSettle();
    expect(find.text("You're going!"), findsOneWidget);

    // Verify reminder update persisted.
    final repo = SessionsRepository(LocalStorageService(prefs));
    expect(
      repo
          .loadSessions()
          .firstWhere((s) => s.id == 'seed_ses_1')
          .reminderMinutesBefore,
      60,
    );
  });
}
