import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/app/theme/app_colors.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/daily_study/presentation/providers/daily_activity_provider.dart';
import 'package:study_circle/features/planner/presentation/providers/goals_provider.dart';
import 'package:study_circle/features/progress/domain/models/progress_entry.dart';
import 'package:study_circle/features/quiz/presentation/providers/quiz_provider.dart';
import 'package:study_circle/features/sessions/presentation/providers/sessions_provider.dart';

/// Unified dashboard tracking completed goals, learning activities, quizzes, and sessions.
class ProgressTrackerScreen extends ConsumerStatefulWidget {
  const ProgressTrackerScreen({super.key});

  @override
  ConsumerState<ProgressTrackerScreen> createState() =>
      _ProgressTrackerScreenState();
}

class _ProgressTrackerScreenState extends ConsumerState<ProgressTrackerScreen> {
  CompletedItemKind? _selectedFilter;

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final user = ref.watch(authProvider).currentUser;
    final goals = ref.watch(goalsProvider);
    final activities = ref.watch(dailyActivitiesProvider);
    final quizAttempts = ref.watch(quizAttemptsProvider);
    final quizzes = ref.watch(quizzesListProvider);
    final sessions = ref.watch(sessionsProvider);

    final snapshot = ProgressSnapshot.build(
      goals: goals,
      activities: activities,
      quizAttempts: quizAttempts,
      quizzes: quizzes,
      sessions: sessions,
      currentUserId: user?.id,
    );

    final filteredLog = _selectedFilter == null
        ? snapshot.completedLog
        : snapshot.completedLog
            .where((item) => item.kind == _selectedFilter)
            .toList();

    final overallPercent = (snapshot.overallProgress * 100).round();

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
        title: const Text('Learning Progress'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              AppConstants.spacingXl,
            ),
            children: [
              // Overall learning achievement hero card.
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
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.insights_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${snapshot.totalCompletedItems} Completed',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${snapshot.formattedStudyTime} of focused learning logged',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.86),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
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
                    const SizedBox(height: AppConstants.spacingMd),
                    Text(
                      'Goal & activity completion rate',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: snapshot.overallProgress,
                        ),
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
              // 4-category breakdown grid.
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = AppConstants.spacingSm;
                  final cols = constraints.maxWidth >= 680 ? 4 : 2;
                  final width =
                      (constraints.maxWidth - spacing * (cols - 1)) / cols;
                  final tiles = [
                    _CategoryMetricTile(
                      icon: Icons.flag_rounded,
                      label: 'Goals Done',
                      value:
                          '${snapshot.completedGoals}/${snapshot.totalGoals}',
                      color: const Color(0xFF059669),
                      onTap: () => context.push(AppRoutes.planner),
                    ),
                    _CategoryMetricTile(
                      icon: Icons.task_alt_rounded,
                      label: 'Activities',
                      value:
                          '${snapshot.completedActivities}/${snapshot.totalActivities}',
                      color: const Color(0xFF0D9488),
                      onTap: () => context.push(AppRoutes.dailyStudy),
                    ),
                    _CategoryMetricTile(
                      icon: Icons.quiz_rounded,
                      label: snapshot.avgQuizAccuracyPercent == null
                          ? 'Quizzes Taken'
                          : 'Quizzes (${snapshot.avgQuizAccuracyPercent}%)',
                      value: '${snapshot.quizAttemptCount}',
                      color: const Color(0xFF7C3AED),
                      onTap: () => context.push(AppRoutes.quizzes),
                    ),
                    _CategoryMetricTile(
                      icon: Icons.event_available_rounded,
                      label: 'Sessions Attended',
                      value: '${snapshot.attendedSessionsCount}',
                      color: const Color(0xFFD97706),
                      onTap: () => context.push(AppRoutes.sessions),
                    ),
                  ];

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (final tile in tiles)
                        SizedBox(width: width, child: tile),
                    ],
                  );
                },
              ),
              // Per-subject progress breakdown.
              if (snapshot.subjectSummaries.isNotEmpty) ...[
                const SizedBox(height: AppConstants.spacingLg),
                Text(
                  'Progress by Subject',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingSm),
                SectionCard(
                  padding: const EdgeInsets.all(AppConstants.spacingMd),
                  child: Column(
                    children: [
                      for (var i = 0;
                          i < snapshot.subjectSummaries.length;
                          i++) ...[
                        if (i > 0) const Divider(height: 20),
                        _SubjectProgressRow(
                          summary: snapshot.subjectSummaries[i],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spacingLg),
              // Completed activity log with category filters.
              Text(
                'Completed History',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingXs,
                children: [
                  ChoiceChip(
                    label: Text('All (${snapshot.completedLog.length})'),
                    selected: _selectedFilter == null,
                    onSelected: (_) => setState(() => _selectedFilter = null),
                  ),
                  for (final kind in CompletedItemKind.values)
                    ChoiceChip(
                      avatar: Icon(
                        kind.icon,
                        size: 15,
                        color: _selectedFilter == kind
                            ? colorScheme.onSecondaryContainer
                            : kind.color,
                      ),
                      label: Text(
                        '${kind.label} (${snapshot.completedLog.where((e) => e.kind == kind).length})',
                      ),
                      selected: _selectedFilter == kind,
                      onSelected: (_) {
                        setState(() {
                          _selectedFilter =
                              _selectedFilter == kind ? null : kind;
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingMd),
              if (filteredLog.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppConstants.spacingLg),
                  child: EmptyStateView(
                    icon: Icons.emoji_events_outlined,
                    title: 'No Completed Items Here Yet',
                    message:
                        'Finish a goal, daily activity, or quiz to see it logged in your learning history.',
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < filteredLog.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingSm),
                      _CompletedLogCard(
                        item: filteredLog[i],
                        timeLabel: _formatDate(filteredLog[i].completedAt),
                        onTap: () => context.push(filteredLog[i].targetRoute),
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

class _CategoryMetricTile extends StatelessWidget {
  const _CategoryMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SubjectProgressRow extends StatelessWidget {
  const _SubjectProgressRow({required this.summary});

  final SubjectProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = summary.subject.accentColor;
    final mins = summary.minutesLogged;
    final timeNote = mins == 0
        ? ''
        : mins < 60
            ? ' • ${mins}m'
            : ' • ${mins ~/ 60}h ${mins % 60 == 0 ? '' : '${mins % 60}m'}'.trimRight();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(summary.subject.icon, color: accent, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                summary.subject.name,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${summary.completedCount}/${summary.totalCount}$timeNote',
              style: theme.textTheme.labelSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: summary.progress,
            minHeight: 7,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
        ),
      ],
    );
  }
}

class _CompletedLogCard extends StatelessWidget {
  const _CompletedLogCard({
    required this.item,
    required this.timeLabel,
    required this.onTap,
  });

  final CompletedLogItem item;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final tone = item.kind.color;

    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: isDark ? 0.24 : 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.kind.icon, color: tone, size: 20),
          ),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.subtitle} • $timeLabel',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppConstants.spacingSm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: tone.withValues(alpha: isDark ? 0.22 : 0.11),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              item.badgeLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isDark ? Colors.white : tone,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
