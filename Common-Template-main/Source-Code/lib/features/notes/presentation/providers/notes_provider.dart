import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/features/notes/data/notes_repository.dart';
import 'package:study_circle/features/notes/domain/models/study_note.dart';

/// Holds all shared study notes and exposes upload/delete operations.
class NotesNotifier extends Notifier<List<StudyNote>> {
  @override
  List<StudyNote> build() {
    final repository = ref.watch(notesRepositoryProvider);
    return repository.loadNotes();
  }

  List<StudyNote> notesForCircle(String circleId) {
    return state.where((n) => n.circleId == circleId).toList();
  }

  Future<StudyNote> addNote({
    required String circleId,
    required String subjectId,
    required String title,
    required String content,
    required String authorId,
    required String authorName,
    List<String> tags = const [],
    String? attachmentName,
    String? attachmentType,
    int? attachmentSizeBytes,
    String? attachmentBase64,
  }) async {
    final created = await ref.read(notesRepositoryProvider).addNote(
          circleId: circleId,
          subjectId: subjectId,
          title: title,
          content: content,
          authorId: authorId,
          authorName: authorName,
          tags: tags,
          attachmentName: attachmentName,
          attachmentType: attachmentType,
          attachmentSizeBytes: attachmentSizeBytes,
          attachmentBase64: attachmentBase64,
        );
    state = [created, ...state];
    return created;
  }

  Future<void> deleteNote({
    required String noteId,
    required String userId,
  }) async {
    final updated = await ref.read(notesRepositoryProvider).deleteNote(
          noteId: noteId,
          userId: userId,
        );
    state = updated;
  }
}

final notesProvider = NotifierProvider<NotesNotifier, List<StudyNote>>(
  NotesNotifier.new,
);
