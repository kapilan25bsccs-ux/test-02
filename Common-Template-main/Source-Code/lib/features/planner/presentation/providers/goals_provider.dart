import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/features/planner/data/goals_repository.dart';
import 'package:study_circle/features/planner/domain/models/weekly_goal.dart';

/// Holds all weekly study goals and exposes add, edit, progress, and delete actions.
class GoalsNotifier extends Notifier<List<WeeklyGoal>> {
  @override
  List<WeeklyGoal> build() {
    return ref.watch(goalsRepositoryProvider).loadGoals();
  }

  Future<void> addGoal({
    required String title,
    required String subjectId,
    required String weekKey,
    required int targetValue,
    required GoalUnit unit,
    int completedValue = 0,
    String notes = '',
  }) async {
    final updated = await ref.read(goalsRepositoryProvider).addGoal(
          title: title,
          subjectId: subjectId,
          weekKey: weekKey,
          targetValue: targetValue,
          unit: unit,
          completedValue: completedValue,
          notes: notes,
        );
    state = updated;
  }

  Future<void> updateGoal({
    required String id,
    required String title,
    required String subjectId,
    required int targetValue,
    required int completedValue,
    required GoalUnit unit,
    String notes = '',
  }) async {
    final updated = await ref.read(goalsRepositoryProvider).updateGoal(
          id: id,
          title: title,
          subjectId: subjectId,
          targetValue: targetValue,
          completedValue: completedValue,
          unit: unit,
          notes: notes,
        );
    state = updated;
  }

  Future<void> adjustProgress({
    required String id,
    required int delta,
  }) async {
    final updated = await ref.read(goalsRepositoryProvider).adjustProgress(
          id: id,
          delta: delta,
        );
    state = updated;
  }

  Future<void> toggleComplete(String id) async {
    final updated = await ref.read(goalsRepositoryProvider).toggleComplete(id);
    state = updated;
  }

  Future<void> deleteGoal(String id) async {
    final updated = await ref.read(goalsRepositoryProvider).deleteGoal(id);
    state = updated;
  }
}

final goalsProvider = NotifierProvider<GoalsNotifier, List<WeeklyGoal>>(
  GoalsNotifier.new,
);
