import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/planner/domain/models/weekly_goal.dart';

/// Offline-first repository persisting weekly study goals in [LocalStorageService].
class GoalsRepository {
  GoalsRepository(this._storage);

  final LocalStorageService _storage;

  List<WeeklyGoal> loadGoals() {
    final raw = _storage.getString(AppConstants.weeklyGoalsKey);
    if (raw == null || raw.isEmpty) {
      return _seedGoals();
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(WeeklyGoal.fromJson)
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    } on FormatException {
      return _seedGoals();
    }
  }

  Future<List<WeeklyGoal>> addGoal({
    required String title,
    required String subjectId,
    required String weekKey,
    required int targetValue,
    required GoalUnit unit,
    int completedValue = 0,
    String notes = '',
  }) async {
    final goals = loadGoals();
    final safeTarget = targetValue.clamp(1, 500);
    final safeCompleted = completedValue.clamp(0, safeTarget);
    final created = WeeklyGoal(
      id: _generateId(),
      title: title.trim(),
      subjectId: subjectId,
      weekKey: weekKey,
      targetValue: safeTarget,
      completedValue: safeCompleted,
      unit: unit,
      notes: notes.trim(),
      updatedAt: DateTime.now(),
    );

    final updated = [created, ...goals];
    await _saveAll(updated);
    return updated;
  }

  Future<List<WeeklyGoal>> updateGoal({
    required String id,
    required String title,
    required String subjectId,
    required int targetValue,
    required int completedValue,
    required GoalUnit unit,
    String notes = '',
  }) async {
    final goals = loadGoals();
    final index = goals.indexWhere((g) => g.id == id);
    if (index == -1) return goals;

    final safeTarget = targetValue.clamp(1, 500);
    final safeCompleted = completedValue.clamp(0, safeTarget);

    goals[index] = goals[index].copyWith(
      title: title.trim(),
      subjectId: subjectId,
      targetValue: safeTarget,
      completedValue: safeCompleted,
      unit: unit,
      notes: notes.trim(),
      updatedAt: DateTime.now(),
    );
    await _saveAll(goals);
    return goals;
  }

  Future<List<WeeklyGoal>> adjustProgress({
    required String id,
    required int delta,
  }) async {
    final goals = loadGoals();
    final index = goals.indexWhere((g) => g.id == id);
    if (index == -1) return goals;

    final current = goals[index];
    final nextValue = (current.completedValue + delta).clamp(
      0,
      current.targetValue,
    );
    goals[index] = current.copyWith(
      completedValue: nextValue,
      updatedAt: DateTime.now(),
    );
    await _saveAll(goals);
    return goals;
  }

  Future<List<WeeklyGoal>> toggleComplete(String id) async {
    final goals = loadGoals();
    final index = goals.indexWhere((g) => g.id == id);
    if (index == -1) return goals;

    final current = goals[index];
    final nextValue = current.isCompleted ? 0 : current.targetValue;
    goals[index] = current.copyWith(
      completedValue: nextValue,
      updatedAt: DateTime.now(),
    );
    await _saveAll(goals);
    return goals;
  }

  Future<List<WeeklyGoal>> deleteGoal(String id) async {
    final goals = loadGoals();
    goals.removeWhere((g) => g.id == id);
    await _saveAll(goals);
    return goals;
  }

  Future<void> _saveAll(List<WeeklyGoal> goals) async {
    final encoded = jsonEncode(goals.map((g) => g.toJson()).toList());
    await _storage.setString(AppConstants.weeklyGoalsKey, encoded);
  }

  String _generateId() {
    final random = Random.secure();
    final bytes = List<int>.generate(8, (_) => random.nextInt(256));
    return 'goal_${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  List<WeeklyGoal> _seedGoals() {
    final now = DateTime.now();
    final thisWeek = weekKeyFor(now);
    return [
      WeeklyGoal(
        id: 'seed_goal_1',
        title: 'Solve graph & DP practice sets',
        subjectId: 'algorithms',
        weekKey: thisWeek,
        targetValue: 10,
        completedValue: 6,
        unit: GoalUnit.problems,
        notes: 'Focus on BFS, Dijkstra, and 1D/2D dynamic programming.',
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      WeeklyGoal(
        id: 'seed_goal_2',
        title: 'Linear Algebra deep study',
        subjectId: 'mathematics',
        weekKey: thisWeek,
        targetValue: 6,
        completedValue: 4,
        unit: GoalUnit.hours,
        notes: 'Review eigenvalues and orthogonality proofs.',
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
      WeeklyGoal(
        id: 'seed_goal_3',
        title: 'Complete Flutter architecture chapters',
        subjectId: 'mobile_dev',
        weekKey: thisWeek,
        targetValue: 3,
        completedValue: 3,
        unit: GoalUnit.chapters,
        notes: 'Riverpod 3 notifiers and GoRouter shell routes.',
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      WeeklyGoal(
        id: 'seed_goal_4',
        title: 'Take midterm practice quizzes',
        subjectId: 'ai_ml',
        weekKey: thisWeek,
        targetValue: 2,
        completedValue: 0,
        unit: GoalUnit.quizzes,
        notes: 'Aim for 80%+ accuracy on both attempts.',
        updatedAt: now.subtract(const Duration(hours: 8)),
      ),
    ];
  }
}

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return GoalsRepository(storage);
});
