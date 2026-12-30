import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/features/daily_study/data/daily_activity_repository.dart';
import 'package:study_circle/features/daily_study/domain/models/daily_activity.dart';

/// Holds daily study activities across dates and exposes CRUD + completion toggling.
class DailyActivitiesNotifier extends Notifier<List<DailyActivity>> {
  @override
  List<DailyActivity> build() {
    return ref.watch(dailyActivityRepositoryProvider).loadActivities();
  }

  Future<void> addActivity({
    required String title,
    required String subjectId,
    required String dateKey,
    required int startHour,
    required int startMinute,
    required int durationMinutes,
    required ActivityType type,
    String notes = '',
  }) async {
    final updated =
        await ref.read(dailyActivityRepositoryProvider).addActivity(
              title: title,
              subjectId: subjectId,
              dateKey: dateKey,
              startHour: startHour,
              startMinute: startMinute,
              durationMinutes: durationMinutes,
              type: type,
              notes: notes,
            );
    state = updated;
  }

  Future<void> updateActivity({
    required String id,
    required String title,
    required String subjectId,
    required int startHour,
    required int startMinute,
    required int durationMinutes,
    required ActivityType type,
    String notes = '',
  }) async {
    final updated =
        await ref.read(dailyActivityRepositoryProvider).updateActivity(
              id: id,
              title: title,
              subjectId: subjectId,
              startHour: startHour,
              startMinute: startMinute,
              durationMinutes: durationMinutes,
              type: type,
              notes: notes,
            );
    state = updated;
  }

  Future<void> toggleCompleted(String id) async {
    final updated =
        await ref.read(dailyActivityRepositoryProvider).toggleCompleted(id);
    state = updated;
  }

  Future<void> deleteActivity(String id) async {
    final updated =
        await ref.read(dailyActivityRepositoryProvider).deleteActivity(id);
    state = updated;
  }
}

final dailyActivitiesProvider =
    NotifierProvider<DailyActivitiesNotifier, List<DailyActivity>>(
  DailyActivitiesNotifier.new,
);
