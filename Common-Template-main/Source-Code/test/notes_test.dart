import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/notes/data/notes_repository.dart';
import 'package:study_circle/features/notes/presentation/screens/note_detail_screen.dart';
import 'package:study_circle/features/notes/presentation/screens/notes_screen.dart';
import 'package:study_circle/features/notes/presentation/screens/upload_note_screen.dart';

void main() {
  group('NotesRepository', () {
    late SharedPreferences prefs;
    late NotesRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = NotesRepository(LocalStorageService(prefs));
    });

    test('loads seeded notes across study circles', () {
      final notes = repo.loadNotes();
      expect(notes.length, greaterThanOrEqualTo(4));
      expect(notes.any((n) => n.subjectId == 'algorithms'), isTrue);
    });

    test('adds note with attachment, persists, and enforces author-only delete',
        () async {
      final encoded = base64Encode(utf8.encode('BFS Queue template'));
      final created = await repo.addNote(
        circleId: 'seed_algo_cs3',
        subjectId: 'algorithms',
        title: 'Quick BFS Notes',
        content: 'Use a FIFO queue and mark visited on enqueue.',
        authorId: 'u_priya',
        authorName: 'Priya Sharma',
        tags: ['bfs', 'graphs'],
        attachmentName: 'bfs.txt',
        attachmentType: 'txt',
        attachmentSizeBytes: 18,
        attachmentBase64: encoded,
      );

      final reloaded = repo.loadNotes();
      expect(reloaded.first.id, created.id);
      expect(reloaded.first.attachmentName, 'bfs.txt');
      expect(reloaded.first.isTextAttachment, isTrue);

      expect(
        () => repo.deleteNote(noteId: created.id, userId: 'other_user'),
        throwsA(isA<NoteException>()),
      );

      final afterDelete = await repo.deleteNote(
        noteId: created.id,
        userId: 'u_priya',
      );
      expect(afterDelete.any((n) => n.id == created.id), isFalse);
    });
  });

  testWidgets('NotesScreen searches and filters by subject', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: NotesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Shared Notes'), findsOneWidget);
    expect(find.text('Dijkstra & BFS Shortest Path Summary'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'eigenvalues');
    await tester.pumpAndSettle();
    expect(
      find.text('Eigenvalues & Diagonalization Cheat Sheet'),
      findsOneWidget,
    );
    expect(find.text('Dijkstra & BFS Shortest Path Summary'), findsNothing);
  });

  testWidgets('NoteDetailScreen renders content, tags, and text attachment', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = NotesRepository(LocalStorageService(prefs));
    final note = await repo.addNote(
      circleId: 'seed_algo_cs3',
      subjectId: 'algorithms',
      title: 'Binary Search Recap',
      content: 'Always maintain invariant lo <= ans <= hi.',
      authorId: 'u_priya',
      authorName: 'Priya Sharma',
      tags: ['binary-search'],
      attachmentName: 'snippet.txt',
      attachmentType: 'txt',
      attachmentSizeBytes: 24,
      attachmentBase64: base64Encode(utf8.encode('mid = lo + (hi - lo) ~/ 2')),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(home: NoteDetailScreen(noteId: note.id)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Binary Search Recap'), findsOneWidget);
    expect(find.text('Always maintain invariant lo <= ans <= hi.'), findsOneWidget);
    expect(find.text('snippet.txt'), findsOneWidget);
    expect(find.text('mid = lo + (hi - lo) ~/ 2'), findsOneWidget);

    final detailScroll = find
        .descendant(
          of: find.byType(NoteDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    tester.state<ScrollableState>(detailScroll).position.jumpTo(
          tester
              .state<ScrollableState>(detailScroll)
              .position
              .maxScrollExtent,
        );
    await tester.pumpAndSettle();
    expect(find.text('#binary-search'), findsOneWidget);
  });

  testWidgets('UploadNoteScreen validates empty form before uploading', (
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
        child: const MaterialApp(home: UploadNoteScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final scroll = find
        .descendant(
          of: find.byType(UploadNoteScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    final pos = tester.state<ScrollableState>(scroll).position;
    pos.jumpTo(pos.maxScrollExtent);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Upload Note'));
    await tester.pumpAndSettle();

    pos.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('Please enter a note title'), findsOneWidget);
    expect(find.text('Please write note content'), findsOneWidget);
  });
}
