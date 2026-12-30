import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/features/circles/data/circles_repository.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';

/// Holds all study circles and exposes create/join/leave/delete operations.
class CirclesNotifier extends Notifier<List<StudyCircle>> {
  @override
  List<StudyCircle> build() {
    final repository = ref.watch(circlesRepositoryProvider);
    return repository.loadCircles();
  }

  Future<StudyCircle> createCircle({
    required String name,
    required String subjectId,
    required String classLevel,
    required String sectionLabel,
    required String description,
    required String meetingSchedule,
    required int maxMembers,
    required String creatorId,
    required String creatorName,
  }) async {
    final created = await ref.read(circlesRepositoryProvider).createCircle(
          name: name,
          subjectId: subjectId,
          classLevel: classLevel,
          sectionLabel: sectionLabel,
          description: description,
          meetingSchedule: meetingSchedule,
          maxMembers: maxMembers,
          creatorId: creatorId,
          creatorName: creatorName,
        );
    state = [created, ...state];
    return created;
  }

  Future<void> toggleMembership({
    required String circleId,
    required String userId,
  }) async {
    final updated = await ref.read(circlesRepositoryProvider).toggleMembership(
          circleId: circleId,
          userId: userId,
        );
    state = updated;
  }

  Future<void> deleteCircle({
    required String circleId,
    required String userId,
  }) async {
    final updated = await ref.read(circlesRepositoryProvider).deleteCircle(
          circleId: circleId,
          userId: userId,
        );
    state = updated;
  }
}

final circlesProvider =
    NotifierProvider<CirclesNotifier, List<StudyCircle>>(
  CirclesNotifier.new,
);
