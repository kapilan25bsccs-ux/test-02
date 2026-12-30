import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/circles/data/chat_repository.dart';
import 'package:study_circle/features/circles/data/circles_repository.dart';
import 'package:study_circle/features/circles/presentation/screens/circle_chat_screen.dart';
import 'package:study_circle/features/leaderboard/data/kudos_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/helpfulness_entry.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:study_circle/features/materials/data/materials_repository.dart';
import 'package:study_circle/features/notes/data/notes_repository.dart';
import 'package:study_circle/features/notes/presentation/screens/note_detail_screen.dart';
import 'package:study_circle/features/sessions/data/sessions_repository.dart';

void main() {
  test('HelpfulnessCalculator ranks students descending and reflects bonus points',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);

    final user = await AuthRepository(storage).register(
      fullName: 'Priya Sharma',
      email: 'priya@university.edu',
      department: 'Computer Science',
      yearLevel: '3rd Year',
      password: 'StudyPass12!',
    );

    final rankings = HelpfulnessCalculator.buildRankings(
      currentUser: user,
      notes: NotesRepository(storage).loadNotes(),
      materials: MaterialsRepository(storage).loadMaterials(),
      sessions: SessionsRepository(storage).loadSessions(),
      circles: CirclesRepository(storage).loadCircles(),
      chatThreads: ChatRepository(storage).loadAllMessages(),
      extraKudos: const {},
    );

    expect(rankings.length, 9); // 8 seeded peers + current user
    for (var i = 1; i < rankings.length; i++) {
      expect(
        rankings[i - 1].totalPoints,
        greaterThanOrEqualTo(rankings[i].totalPoints),
      );
      expect(rankings[i].rank, greaterThanOrEqualTo(rankings[i - 1].rank));
    }

    // Giving kudos boosts points by HelpfulnessWeights.peerHelpfulVote.
    final kudosRepo = KudosRepository(storage);
    final beforePriya = rankings.firstWhere((e) => e.studentId == user.id);
    final updatedKudos = await kudosRepo.giveHelpfulVote(user.id);

    // Bonus ledger awards (goal/quiz/activity) add on top without double-counting item counts.
    final afterRankings = HelpfulnessCalculator.buildRankings(
      currentUser: user,
      notes: NotesRepository(storage).loadNotes(),
      materials: MaterialsRepository(storage).loadMaterials(),
      sessions: SessionsRepository(storage).loadSessions(),
      circles: CirclesRepository(storage).loadCircles(),
      chatThreads: ChatRepository(storage).loadAllMessages(),
      extraKudos: updatedKudos,
      extraBonusPoints: {
        user.id: HelpfulnessWeights.goalCompleted +
            HelpfulnessWeights.quizCompleted,
      },
    );
    final afterPriya = afterRankings.firstWhere((e) => e.studentId == user.id);
    expect(
      afterPriya.totalPoints,
      beforePriya.totalPoints +
          HelpfulnessWeights.peerHelpfulVote +
          HelpfulnessWeights.goalCompleted +
          HelpfulnessWeights.quizCompleted,
    );
    expect(
      afterPriya.bonusPoints,
      HelpfulnessWeights.goalCompleted + HelpfulnessWeights.quizCompleted,
    );
  });

  test('PointsLedgerRepository persists awards and separates bonus reasons',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PointsLedgerRepository(LocalStorageService(prefs));

    final initial = repo.loadAwards();
    expect(initial, isNotEmpty);

    await repo.recordAward(
      studentId: 'u_priya',
      studentName: 'Priya Sharma',
      reason: PointAwardReason.goalCompleted,
      description: 'Completed weekly algorithms goal',
    );
    await repo.recordAward(
      studentId: 'u_priya',
      studentName: 'Priya Sharma',
      reason: PointAwardReason.noteShared,
      description: 'Shared graph cheat sheet',
    );

    final reloaded = repo.loadAwards();
    expect(reloaded.first.reason, PointAwardReason.noteShared);
    expect(reloaded.first.points, 20);
    expect(PointAwardReason.goalCompleted.isBonusLedgerReason, isTrue);
    expect(PointAwardReason.noteShared.isBonusLedgerReason, isFalse);
  });

  testWidgets('LeaderboardScreen displays podium, awards kudos, and shows history',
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
        child: const MaterialApp(home: LeaderboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Helpfulness Ranking'), findsOneWidget);
    expect(find.text('Top Helpers Leaderboard'), findsOneWidget);
    expect(find.text('Your Current Standing'), findsOneWidget);
    expect(find.text('#1'), findsWidgets);

    final scroll = find
        .descendant(
          of: find.byType(LeaderboardScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('All Students (9)'),
      200,
      scrollable: scroll,
    );
    await tester.scrollUntilVisible(
      find.text('Helpful').first,
      200,
      scrollable: scroll,
    );
    final helpfulButton = find.widgetWithText(TextButton, 'Helpful').first;
    await tester.ensureVisible(helpfulButton);
    await tester.pumpAndSettle();
    await tester.tap(helpfulButton);
    await tester.pumpAndSettle();

    expect(find.textContaining('+10 pts •'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Recent Point Awards'),
      250,
      scrollable: scroll,
    );
    expect(find.text('Recent Point Awards'), findsOneWidget);
    expect(find.textContaining('Received helpful peer kudos'), findsWidgets);
  });

  testWidgets('CircleChatScreen and NoteDetailScreen award helpful points to peers',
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

    // 1. Mark a peer message helpful in CircleChatScreen.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(
          home: CircleChatScreen(circleId: 'seed_algo_cs3'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Helpful').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('+10 pts • Helpful vote sent to'), findsOneWidget);

    // 2. Mark a peer note helpful in NoteDetailScreen.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(
          home: NoteDetailScreen(noteId: 'seed_note_1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final noteScroll = find
        .descendant(
          of: find.byType(NoteDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Mark Note Helpful (+10 pts)'),
      250,
      scrollable: noteScroll,
    );
    await tester.ensureVisible(find.text('Mark Note Helpful (+10 pts)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark Note Helpful (+10 pts)'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('+10 pts • Awarded helpful points to Ananya Das!'),
      findsOneWidget,
    );
  });
}
