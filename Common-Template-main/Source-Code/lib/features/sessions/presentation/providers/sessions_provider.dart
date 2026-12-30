import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/features/sessions/data/sessions_repository.dart';
import 'package:study_circle/features/sessions/domain/models/group_session.dart';

/// Holds all scheduled study circle sessions and exposes create/edit/RSVP/delete actions.
class SessionsNotifier extends Notifier<List<GroupSession>> {
  @override
  List<GroupSession> build() {
    return ref.watch(sessionsRepositoryProvider).loadSessions();
  }

  Future<void> createSession({
    required String circleId,
    required String title,
    required String description,
    required DateTime scheduledAt,
    required int durationMinutes,
    required String locationOrLink,
    required String creatorId,
    required String creatorName,
  }) async {
    final updated = await ref.read(sessionsRepositoryProvider).createSession(
          circleId: circleId,
          title: title,
          description: description,
          scheduledAt: scheduledAt,
          durationMinutes: durationMinutes,
          locationOrLink: locationOrLink,
          creatorId: creatorId,
          creatorName: creatorName,
        );
    state = updated;
  }

  Future<void> updateSession({
    required String id,
    required String circleId,
    required String title,
    required String description,
    required DateTime scheduledAt,
    required int durationMinutes,
    required String locationOrLink,
    required String userId,
  }) async {
    final updated = await ref.read(sessionsRepositoryProvider).updateSession(
          id: id,
          circleId: circleId,
          title: title,
          description: description,
          scheduledAt: scheduledAt,
          durationMinutes: durationMinutes,
          locationOrLink: locationOrLink,
          userId: userId,
        );
    state = updated;
  }

  Future<void> toggleRsvp({
    required String sessionId,
    required String userId,
  }) async {
    final updated = await ref.read(sessionsRepositoryProvider).toggleRsvp(
          sessionId: sessionId,
          userId: userId,
        );
    state = updated;
  }

  Future<void> updateReminder({
    required String sessionId,
    required bool enabled,
    int? minutesBefore,
  }) async {
    final updated = await ref.read(sessionsRepositoryProvider).updateReminder(
          sessionId: sessionId,
          enabled: enabled,
          minutesBefore: minutesBefore,
        );
    state = updated;
  }

  Future<void> deleteSession({
    required String sessionId,
    required String userId,
  }) async {
    final updated = await ref.read(sessionsRepositoryProvider).deleteSession(
          sessionId: sessionId,
          userId: userId,
        );
    state = updated;
  }
}

final sessionsProvider =
    NotifierProvider<SessionsNotifier, List<GroupSession>>(
  SessionsNotifier.new,
);
