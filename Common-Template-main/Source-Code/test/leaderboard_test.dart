import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/circles/data/chat_repository.dart';
import 'package:study_circle/features/circles/data/circles_repository.dart';
import 'package:study_circle/features/leaderboard/data/kudos_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/helpfulness_entry.dart';
import 'package:study_circle/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:study_circle/features/materials/data/materials_repository.dart';
import 'package:study_circle/features/notes/data/notes_repository.dart';
import 'package:study_circle/features/sessions/data/sessions_repository.dart';

void main() {
  test('HelpfulnessCalculator ranks students descending and reflects contributions',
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
    // Strictly non-increasing order by points.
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

    final afterRankings = HelpfulnessCalculator.buildRankings(
      currentUser: user,
      notes: NotesRepository(storage).loadNotes(),
      materials: MaterialsRepository(storage).loadMaterials(),
      sessions: SessionsRepository(storage).loadSessions(),
      circles: CirclesRepository(storage).loadCircles(),
      chatThreads: ChatRepository(storage).loadAllMessages(),
      extraKudos: updatedKudos,
    );
    final afterPriya = afterRankings.firstWhere((e) => e.studentId == user.id);
    expect(
      afterPriya.totalPoints,
      beforePriya.totalPoints + HelpfulnessWeights.peerHelpfulVote,
    );
  });

  testWidgets('LeaderboardScreen displays podium, current user rank, and awards kudos',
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

    // Scroll to the student list and award a Helpful vote.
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

    expect(find.textContaining('Awarded +10 helpful points'), findsOneWidget);
  });
}
