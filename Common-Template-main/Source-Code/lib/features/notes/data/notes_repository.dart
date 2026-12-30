import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/notes/domain/models/study_note.dart';

/// User-facing exception thrown for note operations.
class NoteException implements Exception {
  const NoteException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Offline-first repository persisting shared study notes in [LocalStorageService].
class NotesRepository {
  NotesRepository(this._storage);

  final LocalStorageService _storage;

  List<StudyNote> loadNotes() {
    final raw = _storage.getString(AppConstants.studyNotesKey);
    if (raw == null || raw.isEmpty) {
      return _seedNotes();
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(StudyNote.fromJson)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } on FormatException {
      return _seedNotes();
    }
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
    final notes = loadNotes();
    final note = StudyNote(
      id: _generateId(),
      circleId: circleId,
      subjectId: subjectId,
      title: title.trim(),
      content: content.trim(),
      authorId: authorId,
      authorName: authorName,
      createdAt: DateTime.now(),
      tags: tags.map((t) => t.trim()).where((t) => t.isNotEmpty).toList(),
      attachmentName: attachmentName,
      attachmentType: attachmentType,
      attachmentSizeBytes: attachmentSizeBytes,
      attachmentBase64: attachmentBase64,
    );

    final updated = [note, ...notes];
    await _saveNotes(updated);
    return note;
  }

  Future<List<StudyNote>> deleteNote({
    required String noteId,
    required String userId,
  }) async {
    final notes = loadNotes();
    final index = notes.indexWhere((n) => n.id == noteId);
    if (index == -1) return notes;

    if (notes[index].authorId != userId) {
      throw const NoteException('Only the note author can delete this note.');
    }

    notes.removeAt(index);
    await _saveNotes(notes);
    return notes;
  }

  Future<void> _saveNotes(List<StudyNote> notes) async {
    final encoded = jsonEncode(notes.map((n) => n.toJson()).toList());
    await _storage.setString(AppConstants.studyNotesKey, encoded);
  }

  String _generateId() {
    final random = Random.secure();
    final bytes = List<int>.generate(8, (_) => random.nextInt(256));
    return 'note_${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  List<StudyNote> _seedNotes() {
    final now = DateTime.now();
    return [
      StudyNote(
        id: 'seed_note_1',
        circleId: 'seed_algo_cs3',
        subjectId: 'algorithms',
        title: 'Dijkstra & BFS Shortest Path Summary',
        content:
            'Use BFS for unweighted graphs (O(V + E)).\n\n'
            'Use Dijkstra with a min-heap for non-negative edge weights '
            '(O((V + E) log V)). Remember to skip stale entries when '
            'currentDist > dist[node].\n\n'
            'Key practice: Network Delay Time, Cheapest Flights Within K Stops, '
            'and 0-1 BFS with a deque.',
        authorId: 'm7',
        authorName: 'Ananya Das',
        createdAt: now.subtract(const Duration(hours: 2)),
        tags: const ['graphs', 'midterm', 'revision'],
        attachmentName: 'dijkstra_template.md',
        attachmentType: 'md',
        attachmentSizeBytes: 2450,
      ),
      StudyNote(
        id: 'seed_note_2',
        circleId: 'seed_math_2',
        subjectId: 'mathematics',
        title: 'Eigenvalues & Diagonalization Cheat Sheet',
        content:
            '1. Solve det(A - λI) = 0 to find eigenvalues λ.\n'
            '2. For each λ, find the null space of (A - λI) to get eigenvectors.\n'
            '3. A is diagonalizable iff it has n linearly independent eigenvectors.\n'
            '4. Symmetric matrices always have real eigenvalues and orthogonal eigenvectors.',
        authorId: 'm2',
        authorName: 'Neha Verma',
        createdAt: now.subtract(const Duration(hours: 9)),
        tags: const ['linear-algebra', 'formulas'],
      ),
      StudyNote(
        id: 'seed_note_3',
        circleId: 'seed_uiux_all',
        subjectId: 'ui_ux',
        title: 'Accessibility & Contrast Review Checklist',
        content:
            '• Minimum 4.5:1 contrast for body text and 3:1 for large headings.\n'
            '• Keep interactive tap targets at least 48x48dp.\n'
            '• Never convey status by color alone — pair with an icon or label.\n'
            '• Test keyboard focus order and screen reader labels before shipping.',
        authorId: 'm3',
        authorName: 'Riya Kapoor',
        createdAt: now.subtract(const Duration(days: 1, hours: 3)),
        tags: const ['accessibility', 'figma', 'checklist'],
        attachmentName: 'ux_checklist.pdf',
        attachmentType: 'pdf',
        attachmentSizeBytes: 184320,
      ),
      StudyNote(
        id: 'seed_note_4',
        circleId: 'seed_mobile_3',
        subjectId: 'mobile_dev',
        title: 'Riverpod 3 + GoRouter Shell Architecture',
        content:
            'Keep feature modules self-contained: domain/models, data/repository, '
            'and presentation/(providers, screens, widgets).\n\n'
            'Use StatefulShellRoute.indexedStack so bottom navigation tabs keep '
            'their scroll state when switching between Home, Circles, Focus, and Profile.',
        authorId: 'm5',
        authorName: 'Divya Rao',
        createdAt: now.subtract(const Duration(days: 2)),
        tags: const ['flutter', 'riverpod', 'architecture'],
      ),
      StudyNote(
        id: 'seed_note_5',
        circleId: 'seed_physics_1',
        subjectId: 'physics',
        title: 'Thin Lens & Wave Optics Formula Sheet',
        content:
            '• Lens equation: 1/f = 1/v - 1/u\n'
            '• Magnification: m = v/u\n'
            '• Young double slit fringe width: β = λD / d\n'
            '• Single slit first minimum: a sin(θ) = λ',
        authorId: 'm6',
        authorName: 'Rohan Iyer',
        createdAt: now.subtract(const Duration(days: 3)),
        tags: const ['optics', 'exam-prep'],
        attachmentName: 'optics_sheet.pdf',
        attachmentType: 'pdf',
        attachmentSizeBytes: 98400,
      ),
    ];
  }
}

final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return NotesRepository(storage);
});
