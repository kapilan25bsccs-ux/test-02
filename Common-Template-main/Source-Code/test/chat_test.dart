import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/circles/data/chat_repository.dart';
import 'package:study_circle/features/circles/presentation/screens/circle_chat_screen.dart';

void main() {
  group('ChatRepository', () {
    late SharedPreferences prefs;
    late ChatRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = ChatRepository(LocalStorageService(prefs));
    });

    test('loads seeded messages for study circles', () {
      final messages = repo.messagesForCircle('seed_algo_cs3');
      expect(messages.length, greaterThanOrEqualTo(2));
      expect(messages.first.senderName, 'Aarav Mehta');
    });

    test('sends, receives, persists, and deletes only own messages', () async {
      await repo.addMessage(
        circleId: 'seed_algo_cs3',
        senderId: 'u_priya',
        senderName: 'Priya Sharma',
        text: 'Hello team!',
      );
      await repo.addMessage(
        circleId: 'seed_algo_cs3',
        senderId: 'u_peer',
        senderName: 'Rohan Iyer',
        text: 'Welcome Priya!',
      );

      final loaded = repo.messagesForCircle('seed_algo_cs3');
      expect(loaded.any((m) => m.text == 'Hello team!'), isTrue);
      expect(loaded.any((m) => m.text == 'Welcome Priya!'), isTrue);

      final peerMsg = loaded.firstWhere((m) => m.text == 'Welcome Priya!');
      await repo.deleteMessage(
        circleId: 'seed_algo_cs3',
        messageId: peerMsg.id,
        userId: 'u_priya',
      );
      expect(
        repo
            .messagesForCircle('seed_algo_cs3')
            .any((m) => m.id == peerMsg.id),
        isTrue,
      );

      final ownMsg = loaded.firstWhere((m) => m.text == 'Hello team!');
      await repo.deleteMessage(
        circleId: 'seed_algo_cs3',
        messageId: ownMsg.id,
        userId: 'u_priya',
      );
      expect(
        repo
            .messagesForCircle('seed_algo_cs3')
            .any((m) => m.id == ownMsg.id),
        isFalse,
      );
    });
  });

  testWidgets('CircleChatScreen gates non-members, sends, and receives messages',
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
        child: const MaterialApp(
          home: CircleChatScreen(circleId: 'seed_algo_cs3'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Seeded messages display immediately.
    expect(find.text('Aarav Mehta'), findsOneWidget);
    expect(find.text('Join to Chat'), findsOneWidget);

    // Join the circle to unlock the message composer.
    await tester.tap(find.text('Join to Chat'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Send message'), findsOneWidget);

    // Type and send a message.
    await tester.enterText(
      find.byType(TextField),
      'Excited for tonight session!',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(find.text('Excited for tonight session!'), findsOneWidget);

    // Trigger an incoming peer message via the chat options menu.
    await tester.tap(find.byTooltip('Chat options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Receive sample reply'));
    await tester.pumpAndSettle();
    expect(
      find.text('Count me in! I will bring my summary notes too.'),
      findsOneWidget,
    );
  });
}
