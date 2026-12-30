import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/theme/app_colors.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/planner/domain/models/weekly_goal.dart';
import 'package:study_circle/features/planner/presentation/providers/goals_provider.dart';
import 'package:study_circle/features/planner/presentation/widgets/goal_form_sheet.dart';
import 'package:study_circle/features/planner/presentation/widgets/weekly_goal_card.dart';

enum _GoalStatusFilter { all, inProgress, completed }

/// Full Weekly Study Goals & Planner screen with add, edit, delete, and live progress tracking.
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late DateTime _selectedWeekStart;
  _GoalStatusFilter _statusFilter = _GoalStatusFilter.all;

  @override
  void initState() {
    super.initState();
    _selectedWeekStart = weekStartFor(DateTime.now());
  }

  String _formatWeekRange(DateTime start) {
    final end = start.add(const Duration(days: 6));
    final startLabel = '${_monthNames[start.month - 1]} ${start.day}';
    final endLabel = '${_monthNames[end.month - 1]} ${end.day}';
    return '$startLabel – $endLabel';
  }

  String _weekSubtitle(DateTime start) {
    final current = weekStartFor(DateTime.now());
    final diffWeeks = start.difference(current).inDays ~/ 7;
    if (diffWeeks == 0) return 'This Week';
    if (diffWeeks == -1) return 'Last Week';
    if (diffWeeks == 1) return 'Next Week';
    return diffWeeks < 0
        ? '${-diffWeeks} weeks ago'
        : 'In $diffWeeks weeks';
  }

  Future<void> _openAddGoal() async {
    final user = ref.read(authProvider).currentUser;
    final defaultSubject = (user != null && user.selectedSubjects.isNotEmpty)
        ? user.selectedSubjects.first
        : null;

    final result = await showGoalFormSheet(
      context,
      defaultSubjectId: defaultSubject,
    );
    if (result == null || !mounted) return;

    await ref.read(goalsProvider.notifier).addGoal(
          title: result.title,
          subjectId: result.subjectId,
          weekKey: weekKeyFor(_selectedWeekStart),
          targetValue: result.targetValue,
          completedValue: result.completedValue,
          unit: result.unit,
          notes: result.notes,
        );

    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Added goal "${result.title}"')),
        );
    }
  }

  Future<void> _openEditGoal(WeeklyGoal goal) async {
    final result = await showGoalFormSheet(context, existingGoal: goal);
    if (result == null || !mounted) return;

    await ref.read(goalsProvider.notifier).updateGoal(
          id: goal.id,
          title: result.title,
          subjectId: result.subjectId,
          targetValue: result.targetValue,
          completedValue: result.completedValue,
          unit: result.unit,
          notes: result.notes,
        );

    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Updated "${result.title}"')),
        );
    }
  }

  Future<void> _confirmDelete(WeeklyGoal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Weekly Goal?'),
        content: Text('Remove "${goal.title}" from your planner?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await ref.read(goalsProvider.notifier).deleteGoal(goal.id);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Deleted "${goal.title}"')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final allGoals = ref.watch(goalsProvider);
    final selectedKey = weekKeyFor(_selectedWeekStart);

    final weekGoals = allGoals.where((g) => g.weekKey == selectedKey).toList();
    final completedCount = weekGoals.where((g) => g.isCompleted).length;
    final inProgressCount = weekGoals.length - completedCount;
    final overallProgress = weekGoals.isEmpty
        ? 0.0
        : weekGoals.fold<double>(0, (sum, g) => sum + g.progress) /
            weekGoals.length;
    final overallPercent = (overallProgress * 100).round();

    final filtered = weekGoals.where((goal) {
      return switch (_statusFilter) {
        _GoalStatusFilter.all => true,
        _GoalStatusFilter.inProgress => !goal.isCompleted,
        _GoalStatusFilter.completed => goal.isCompleted,
      };
    }).toList();

    final heroGradient = isDark
        ? const [
            AppColors.splashStartDark,
            AppColors.splashMidDark,
            AppColors.splashEndDark,
          ]
        : const [
            AppColors.splashStartLight,
            AppColors.splashMidLight,
            AppColors.splashEndLight,
          ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekly Study Goals'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingSm),
            child: TextButton.icon(
              onPressed: _openAddGoal,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddGoal,
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('Add Goal'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              96,
            ),
            children: [
              // Week selector bar.
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.55,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous week',
                      onPressed: () {
                        setState(() {
                          _selectedWeekStart = _selectedWeekStart.subtract(
                            const Duration(days: 7),
                          );
                        });
                      },
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            _weekSubtitle(_selectedWeekStart),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _formatWeekRange(_selectedWeekStart),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next week',
                      onPressed: () {
                        setState(() {
                          _selectedWeekStart = _selectedWeekStart.add(
                            const Duration(days: 7),
                          );
                        });
                      },
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Weekly Progress Hero Card.
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: heroGradient,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Weekly Progress',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$overallPercent%',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingXs),
                    Text(
                      weekGoals.isEmpty
                          ? 'No goals set for this week yet.'
                          : '$completedCount of ${weekGoals.length} goals completed',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: overallProgress),
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return LinearProgressIndicator(
                            value: value,
                            minHeight: 10,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.22),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Status filter chips.
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingXs,
                children: [
                  ChoiceChip(
                    label: Text('All (${weekGoals.length})'),
                    selected: _statusFilter == _GoalStatusFilter.all,
                    onSelected: (_) =>
                        setState(() => _statusFilter = _GoalStatusFilter.all),
                  ),
                  ChoiceChip(
                    label: Text('In Progress ($inProgressCount)'),
                    selected: _statusFilter == _GoalStatusFilter.inProgress,
                    onSelected: (_) => setState(
                      () => _statusFilter = _GoalStatusFilter.inProgress,
                    ),
                  ),
                  ChoiceChip(
                    label: Text('Completed ($completedCount)'),
                    selected: _statusFilter == _GoalStatusFilter.completed,
                    onSelected: (_) => setState(
                      () => _statusFilter = _GoalStatusFilter.completed,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingMd),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.spacingLg,
                  ),
                  child: EmptyStateView(
                    icon: Icons.flag_rounded,
                    title: weekGoals.isEmpty
                        ? 'Plan This Week’s Goals'
                        : 'No Goals in This View',
                    message: weekGoals.isEmpty
                        ? 'Set measurable targets by subject to stay on track all week.'
                        : 'Try switching the status filter or add another goal.',
                    action: FilledButton.icon(
                      onPressed: _openAddGoal,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Goal'),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingMd),
                      WeeklyGoalCard(
                        goal: filtered[i],
                        onIncrement: () async {
                          final wasDone = filtered[i].isCompleted;
                          await ref
                              .read(goalsProvider.notifier)
                              .adjustProgress(id: filtered[i].id, delta: 1);
                          final nowDone =
                              !wasDone && (filtered[i].completedValue + 1 >= filtered[i].targetValue);
                          final user = ref.read(authProvider).currentUser;
                          if (nowDone && user != null) {
                            await ref
                                .read(pointsLedgerProvider.notifier)
                                .awardPoints(
                                  studentId: user.id,
                                  studentName: user.fullName,
                                  reason: PointAwardReason.goalCompleted,
                                  description:
                                      'Completed goal "${filtered[i].title}"',
                                );
                            if (context.mounted) {
                              showPointsAwardedSnackBar(
                                context,
                                points:
                                    PointAwardReason.goalCompleted.defaultPoints,
                                message: 'Goal completed!',
                              );
                            }
                          }
                        },
                        onDecrement: () => ref
                            .read(goalsProvider.notifier)
                            .adjustProgress(id: filtered[i].id, delta: -1),
                        onToggleComplete: () async {
                          final wasDone = filtered[i].isCompleted;
                          await ref
                              .read(goalsProvider.notifier)
                              .toggleComplete(filtered[i].id);
                          final user = ref.read(authProvider).currentUser;
                          if (!wasDone && user != null) {
                            await ref
                                .read(pointsLedgerProvider.notifier)
                                .awardPoints(
                                  studentId: user.id,
                                  studentName: user.fullName,
                                  reason: PointAwardReason.goalCompleted,
                                  description:
                                      'Completed goal "${filtered[i].title}"',
                                );
                            if (context.mounted) {
                              showPointsAwardedSnackBar(
                                context,
                                points:
                                    PointAwardReason.goalCompleted.defaultPoints,
                                message: 'Goal completed!',
                              );
                            }
                          }
                        },
                        onEdit: () => _openEditGoal(filtered[i]),
                        onDelete: () => _confirmDelete(filtered[i]),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
