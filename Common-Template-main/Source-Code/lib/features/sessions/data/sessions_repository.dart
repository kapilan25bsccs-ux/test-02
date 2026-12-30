import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/sessions/domain/models/group_session.dart';

/// User-facing exception thrown for group session operations.
class SessionException implements Exception {
  const SessionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Offline-first repository persisting scheduled study circle sessions.
class SessionsRepository {
  SessionsRepository(this._storage);

  final LocalStorageService _storage;

  List<GroupSession> loadSessions() {
    final raw = _storage.getString(AppConstants.groupSessionsKey);
    if (raw == null || raw.isEmpty) {
      return _seedSessions();
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(GroupSession.fromJson)
          .toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    } on FormatException {
      return _seedSessions();
    }
  }

  Future<List<GroupSession>> createSession({
    required String circleId,
    required String title,
    required String description,
    required DateTime scheduledAt,
    required int durationMinutes,
    required String locationOrLink,
    required String creatorId,
    required String creatorName,
  }) async {
    final sessions = loadSessions();
    final created = GroupSession(
      id: _generateId(),
      circleId: circleId,
      title: title.trim(),
      description: description.trim(),
      scheduledAt: scheduledAt,
      durationMinutes: durationMinutes,
      locationOrLink: locationOrLink.trim(),
      createdById: creatorId,
      createdByName: creatorName,
      attendeeIds: [creatorId],
      createdAt: DateTime.now(),
    );

    final updated = [...sessions, created]
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    await _saveAll(updated);
    return updated;
  }

  Future<List<GroupSession>> updateSession({
    required String id,
    required String circleId,
    required String title,
    required String description,
    required DateTime scheduledAt,
    required int durationMinutes,
    required String locationOrLink,
    required String userId,
  }) async {
    final sessions = loadSessions();
    final index = sessions.indexWhere((s) => s.id == id);
    if (index == -1) {
      throw const SessionException('Session no longer exists.');
    }
    if (sessions[index].createdById != userId) {
      throw const SessionException('Only the session host can edit it.');
    }

    sessions[index] = sessions[index].copyWith(
      circleId: circleId,
      title: title.trim(),
      description: description.trim(),
      scheduledAt: scheduledAt,
      durationMinutes: durationMinutes,
      locationOrLink: locationOrLink.trim(),
    );
    sessions.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    await _saveAll(sessions);
    return sessions;
  }

  Future<List<GroupSession>> toggleRsvp({
    required String sessionId,
    required String userId,
  }) async {
    final sessions = loadSessions();
    final index = sessions.indexWhere((s) => s.id == sessionId);
    if (index == -1) {
      throw const SessionException('Session no longer exists.');
    }

    final target = sessions[index];
    final attendees = List<String>.from(target.attendeeIds);
    if (attendees.contains(userId)) {
      attendees.remove(userId);
    } else {
      attendees.add(userId);
    }
    sessions[index] = target.copyWith(attendeeIds: attendees);
    await _saveAll(sessions);
    return sessions;
  }

  Future<List<GroupSession>> updateReminder({
    required String sessionId,
    required bool enabled,
    int? minutesBefore,
  }) async {
    final sessions = loadSessions();
    final index = sessions.indexWhere((s) => s.id == sessionId);
    if (index == -1) {
      throw const SessionException('Session no longer exists.');
    }

    final current = sessions[index];
    sessions[index] = current.copyWith(
      reminderEnabled: enabled,
      reminderMinutesBefore: minutesBefore ?? current.reminderMinutesBefore,
    );
    await _saveAll(sessions);
    return sessions;
  }

  Future<List<GroupSession>> deleteSession({
    required String sessionId,
    required String userId,
  }) async {
    final sessions = loadSessions();
    final index = sessions.indexWhere((s) => s.id == sessionId);
    if (index == -1) return sessions;

    if (sessions[index].createdById != userId) {
      throw const SessionException('Only the session host can cancel it.');
    }

    sessions.removeAt(index);
    await _saveAll(sessions);
    return sessions;
  }

  Future<void> _saveAll(List<GroupSession> sessions) async {
    final encoded = jsonEncode(sessions.map((s) => s.toJson()).toList());
    await _storage.setString(AppConstants.groupSessionsKey, encoded);
  }

  String _generateId() {
    final random = Random.secure();
    final bytes = List<int>.generate(8, (_) => random.nextInt(256));
    return 'ses_${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  List<GroupSession> _seedSessions() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 18, 0);
    final inTwoDays = DateTime(now.year, now.month, now.day + 2, 16, 30);
    final inFourDays = DateTime(now.year, now.month, now.day + 4, 17, 0);
    final lastWeek = DateTime(now.year, now.month, now.day - 4, 15, 0);

    return [
      GroupSession(
        id: 'seed_ses_1',
        circleId: 'seed_algo_cs3',
        title: 'Dijkstra & Shortest Paths Workshop',
        description:
            'Walk through priority-queue Dijkstra, 0-1 BFS, and solve 2 timed problems together.',
        scheduledAt: tomorrow,
        durationMinutes: 90,
        locationOrLink: 'Library Study Room 204',
        createdById: 'm1',
        createdByName: 'Aarav Mehta',
        attendeeIds: const ['m1', 'm2', 'm7'],
        createdAt: now.subtract(const Duration(days: 1)),
        reminderEnabled: true,
        reminderMinutesBefore: 30,
      ),
      GroupSession(
        id: 'seed_ses_2',
        circleId: 'seed_math_2',
        title: 'Eigenvalues Problem-Solving Lab',
        description:
            'Work through Problem Set 4 and double-check diagonalization proofs before Friday.',
        scheduledAt: inTwoDays,
        durationMinutes: 60,
        locationOrLink: 'Online • Google Meet',
        createdById: 'm2',
        createdByName: 'Neha Verma',
        attendeeIds: const ['m2', 'm4', 'm8'],
        createdAt: now.subtract(const Duration(hours: 12)),
      ),
      GroupSession(
        id: 'seed_ses_3',
        circleId: 'seed_uiux_all',
        title: 'Portfolio & Figma Prototype Critique',
        description:
            '10-minute rapid feedback rounds focused on hierarchy, spacing, and contrast.',
        scheduledAt: inFourDays,
        durationMinutes: 60,
        locationOrLink: 'Design Studio B',
        createdById: 'm3',
        createdByName: 'Riya Kapoor',
        attendeeIds: const ['m3', 'm5'],
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
      GroupSession(
        id: 'seed_ses_past',
        circleId: 'seed_mobile_3',
        title: 'Riverpod 3 Migration Recap',
        description:
            'Covered NotifierProvider patterns, overrides in tests, and GoRouter shell state.',
        scheduledAt: lastWeek,
        durationMinutes: 60,
        locationOrLink: 'CS Lab 3',
        createdById: 'm5',
        createdByName: 'Divya Rao',
        attendeeIds: const ['m5', 'm1', 'm3'],
        createdAt: lastWeek.subtract(const Duration(days: 2)),
      ),
    ];
  }
}

final sessionsRepositoryProvider = Provider<SessionsRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return SessionsRepository(storage);
});
