import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/daily_study/domain/models/daily_activity.dart';

/// Offline-first repository storing daily subjects and study activities.
class DailyActivityRepository {
  DailyActivityRepository(this._storage);

  final LocalStorageService _storage;

  List<DailyActivity> loadActivities() {
    final raw = _storage.getString(AppConstants.dailyActivitiesKey);
    if (raw == null || raw.isEmpty) {
      return _seedActivities();
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(DailyActivity.fromJson)
          .toList()
        ..sort((a, b) => a.sortMinutes.compareTo(b.sortMinutes));
    } on FormatException {
      return _seedActivities();
    }
  }

  Future<List<DailyActivity>> addActivity({
    required String title,
    required String subjectId,
    required String dateKey,
    required int startHour,
    required int startMinute,
    required int durationMinutes,
    required ActivityType type,
    String notes = '',
  }) async {
    final activities = loadActivities();
    final created = DailyActivity(
      id: _generateId(),
      title: title.trim(),
      subjectId: subjectId,
      dateKey: dateKey,
      startHour: startHour,
      startMinute: startMinute,
      durationMinutes: durationMinutes,
      type: type,
      notes: notes.trim(),
      createdAt: DateTime.now(),
    );

    final updated = [...activities, created]
      ..sort((a, b) => a.sortMinutes.compareTo(b.sortMinutes));
    await _saveAll(updated);
    return updated;
  }

  Future<List<DailyActivity>> updateActivity({
    required String id,
    required String title,
    required String subjectId,
    required int startHour,
    required int startMinute,
    required int durationMinutes,
    required ActivityType type,
    String notes = '',
  }) async {
    final activities = loadActivities();
    final index = activities.indexWhere((a) => a.id == id);
    if (index == -1) return activities;

    activities[index] = activities[index].copyWith(
      title: title.trim(),
      subjectId: subjectId,
      startHour: startHour,
      startMinute: startMinute,
      durationMinutes: durationMinutes,
      type: type,
      notes: notes.trim(),
    );
    activities.sort((a, b) => a.sortMinutes.compareTo(b.sortMinutes));
    await _saveAll(activities);
    return activities;
  }

  Future<List<DailyActivity>> toggleCompleted(String id) async {
    final activities = loadActivities();
    final index = activities.indexWhere((a) => a.id == id);
    if (index == -1) return activities;

    activities[index] = activities[index].copyWith(
      isCompleted: !activities[index].isCompleted,
    );
    await _saveAll(activities);
    return activities;
  }

  Future<List<DailyActivity>> deleteActivity(String id) async {
    final activities = loadActivities();
    activities.removeWhere((a) => a.id == id);
    await _saveAll(activities);
    return activities;
  }

  Future<void> _saveAll(List<DailyActivity> activities) async {
    final encoded = jsonEncode(activities.map((a) => a.toJson()).toList());
    await _storage.setString(AppConstants.dailyActivitiesKey, encoded);
  }

  String _generateId() {
    final random = Random.secure();
    final bytes = List<int>.generate(8, (_) => random.nextInt(256));
    return 'act_${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  List<DailyActivity> _seedActivities() {
    final now = DateTime.now();
    final today = dateKeyFor(now);
    final tomorrow = dateKeyFor(now.add(const Duration(days: 1)));

    return [
      DailyActivity(
        id: 'seed_act_1',
        title: 'Revise BFS & DFS templates',
        subjectId: 'algorithms',
        dateKey: today,
        startHour: 9,
        startMinute: 0,
        durationMinutes: 45,
        type: ActivityType.revision,
        notes: 'Walk through shortest-path edge cases.',
        isCompleted: true,
        createdAt: now,
      ),
      DailyActivity(
        id: 'seed_act_2',
        title: 'Eigenvalue worksheet problems',
        subjectId: 'mathematics',
        dateKey: today,
        startHour: 11,
        startMinute: 30,
        durationMinutes: 60,
        type: ActivityType.practice,
        notes: 'Complete questions 1–6 before lunch.',
        createdAt: now,
      ),
      DailyActivity(
        id: 'seed_act_3',
        title: 'Summarize Riverpod 3 patterns',
        subjectId: 'mobile_dev',
        dateKey: today,
        startHour: 15,
        startMinute: 0,
        durationMinutes: 45,
        type: ActivityType.notes,
        createdAt: now,
      ),
      DailyActivity(
        id: 'seed_act_4',
        title: 'Evening Algorithms Circle session',
        subjectId: 'algorithms',
        dateKey: today,
        startHour: 18,
        startMinute: 0,
        durationMinutes: 60,
        type: ActivityType.groupStudy,
        notes: 'Bring solved Dijkstra examples.',
        createdAt: now,
      ),
      DailyActivity(
        id: 'seed_act_5',
        title: 'UI/UX accessibility quiz prep',
        subjectId: 'ui_ux',
        dateKey: tomorrow,
        startHour: 10,
        startMinute: 0,
        durationMinutes: 30,
        type: ActivityType.quiz,
        createdAt: now,
      ),
    ];
  }
}

final dailyActivityRepositoryProvider = Provider<DailyActivityRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return DailyActivityRepository(storage);
});
