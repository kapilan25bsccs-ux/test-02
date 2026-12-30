import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/theme/app_colors.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/daily_study/domain/models/daily_activity.dart';
import 'package:study_circle/features/daily_study/presentation/providers/daily_activity_provider.dart';
import 'package:study_circle/features/daily_study/presentation/widgets/activity_form_sheet.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/planner/domain/models/weekly_goal.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

enum _DailyViewMode { timeline, bySubject }

/// Screen for creating, organizing, and viewing daily subjects and study activities.
class DailyStudyScreen extends ConsumerStatefulWidget {
  const DailyStudyScreen({super.key});

  @override
  ConsumerState<DailyStudyScreen> createState() => _DailyStudyScreenState();
}

class _DailyStudyScreenState extends ConsumerState<DailyStudyScreen> {
  static const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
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

  late DateTime _selectedDate;
  late DateTime _weekStart;
  String? _filterSubjectId;
  _DailyViewMode _viewMode = _DailyViewMode.timeline;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _weekStart = weekStartFor(_selectedDate);
  }

  String _formatHeaderDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = date.difference(today).inDays;
    final label = '${_monthNames[date.month - 1]} ${date.day}';
    if (diff == 0) return 'Today • $label';
    if (diff == 1) return 'Tomorrow • $label';
    if (diff == -1) return 'Yesterday • $label';
    return label;
  }

  String _formatMinutes(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  Future<void> _openAddActivity() async {
    final user = ref.read(authProvider).currentUser;
    final defaultSubject = _filterSubjectId ??
        ((user != null && user.selectedSubjects.isNotEmpty)
            ? user.selectedSubjects.first
            : null);

    final result = await showActivityFormSheet(
      context,
      defaultSubjectId: defaultSubject,
    );
    if (result == null || !mounted) return;

    await ref.read(dailyActivitiesProvider.notifier).addActivity(
          title: result.title,
          subjectId: result.subjectId,
          dateKey: dateKeyFor(_selectedDate),
          startHour: result.startHour,
          startMinute: result.startMinute,
          durationMinutes: result.durationMinutes,
          type: result.type,
          notes: result.notes,
        );

    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Scheduled "${result.title}"')),
        );
    }
  }

  Future<void> _openEditActivity(DailyActivity activity) async {
    final result = await showActivityFormSheet(
      context,
      existingActivity: activity,
    );
    if (result == null || !mounted) return;

    await ref.read(dailyActivitiesProvider.notifier).updateActivity(
          id: activity.id,
          title: result.title,
          subjectId: result.subjectId,
          startHour: result.startHour,
          startMinute: result.startMinute,
          durationMinutes: result.durationMinutes,
          type: result.type,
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

  Future<void> _confirmDelete(DailyActivity activity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Activity?'),
        content: Text('Remove "${activity.title}" from this day?'),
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
    await ref.read(dailyActivitiesProvider.notifier).deleteActivity(activity.id);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Deleted "${activity.title}"')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final allActivities = ref.watch(dailyActivitiesProvider);
    final todayKey = dateKeyFor(DateTime.now());
    final selectedKey = dateKeyFor(_selectedDate);

    final dayActivities = allActivities
        .where((a) => a.dateKey == selectedKey)
        .toList()
      ..sort((a, b) => a.sortMinutes.compareTo(b.sortMinutes));

    // Distinct subjects scheduled for this day.
    final daySubjectIds = dayActivities.map((a) => a.subjectId).toSet();
    final daySubjects = SubjectCatalog.all
        .where((s) => daySubjectIds.contains(s.id))
        .toList();

    final visibleActivities = _filterSubjectId == null
        ? dayActivities
        : dayActivities
            .where((a) => a.subjectId == _filterSubjectId)
            .toList();

    final totalMinutes =
        dayActivities.fold<int>(0, (sum, a) => sum + a.durationMinutes);
    final completedMinutes = dayActivities
        .where((a) => a.isCompleted)
        .fold<int>(0, (sum, a) => sum + a.durationMinutes);
    final completedCount = dayActivities.where((a) => a.isCompleted).length;
    final progress =
        totalMinutes == 0 ? 0.0 : (completedMinutes / totalMinutes).clamp(0.0, 1.0);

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
        title: const Text('Daily Study'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingSm),
            child: TextButton.icon(
              onPressed: _openAddActivity,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddActivity,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Activity'),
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
              // Interactive 7-day strip with week navigation.
              SectionCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: AppConstants.spacingSm,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous week',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            setState(() {
                              _weekStart = _weekStart.subtract(
                                const Duration(days: 7),
                              );
                              _selectedDate = _selectedDate.subtract(
                                const Duration(days: 7),
                              );
                              _filterSubjectId = null;
                            });
                          },
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: Text(
                            _formatHeaderDate(_selectedDate),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next week',
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            setState(() {
                              _weekStart = _weekStart.add(
                                const Duration(days: 7),
                              );
                              _selectedDate = _selectedDate.add(
                                const Duration(days: 7),
                              );
                              _filterSubjectId = null;
                            });
                          },
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: List.generate(7, (index) {
                        final date = _weekStart.add(Duration(days: index));
                        final key = dateKeyFor(date);
                        final isSelected = key == selectedKey;
                        final isToday = key == todayKey;
                        final hasItems =
                            allActivities.any((a) => a.dateKey == key);

                        return Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              setState(() {
                                _selectedDate = date;
                                _filterSubjectId = null;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colorScheme.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: isToday && !isSelected
                                    ? Border.all(
                                        color: colorScheme.primary.withValues(
                                          alpha: 0.5,
                                        ),
                                      )
                                    : null,
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    _dayLetters[index],
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: isSelected
                                          ? colorScheme.onPrimary.withValues(
                                              alpha: 0.85,
                                            )
                                          : colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${date.day}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: isSelected
                                          ? colorScheme.onPrimary
                                          : colorScheme.onSurface,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: hasItems
                                          ? (isSelected
                                              ? colorScheme.onPrimary
                                              : colorScheme.primary)
                                          : Colors.transparent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Daily progress summary hero card.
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
                          "Day's Study Plan",
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_formatMinutes(completedMinutes)} / ${_formatMinutes(totalMinutes)}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingXs),
                    Text(
                      dayActivities.isEmpty
                          ? 'No study activities scheduled yet.'
                          : '$completedCount of ${dayActivities.length} activities done • ${daySubjects.length} ${daySubjects.length == 1 ? 'subject' : 'subjects'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return LinearProgressIndicator(
                            value: value,
                            minHeight: 8,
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
              // Daily Subjects strip (tap to filter).
              if (daySubjects.isNotEmpty) ...[
                const SizedBox(height: AppConstants.spacingMd),
                Text(
                  'Subjects for This Day',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingXs),
                Wrap(
                  spacing: AppConstants.spacingSm,
                  runSpacing: AppConstants.spacingXs,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _filterSubjectId == null,
                      onSelected: (_) =>
                          setState(() => _filterSubjectId = null),
                    ),
                    for (final subject in daySubjects)
                      ChoiceChip(
                        avatar: Icon(
                          subject.icon,
                          size: 16,
                          color: _filterSubjectId == subject.id
                              ? colorScheme.onSecondaryContainer
                              : subject.accentColor,
                        ),
                        label: Text(subject.name),
                        selected: _filterSubjectId == subject.id,
                        onSelected: (_) {
                          setState(() {
                            _filterSubjectId =
                                _filterSubjectId == subject.id
                                    ? null
                                    : subject.id;
                          });
                        },
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppConstants.spacingMd),
              // View mode toggle (Timeline vs By Subject).
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<_DailyViewMode>(
                  segments: const [
                    ButtonSegment(
                      value: _DailyViewMode.timeline,
                      icon: Icon(Icons.schedule_rounded, size: 18),
                      label: Text('Timeline'),
                    ),
                    ButtonSegment(
                      value: _DailyViewMode.bySubject,
                      icon: Icon(Icons.category_outlined, size: 18),
                      label: Text('By Subject'),
                    ),
                  ],
                  selected: {_viewMode},
                  onSelectionChanged: (selection) {
                    setState(() => _viewMode = selection.first);
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              if (visibleActivities.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.spacingLg,
                  ),
                  child: EmptyStateView(
                    icon: Icons.event_available_rounded,
                    title: 'Nothing Scheduled',
                    message:
                        'Add a subject activity to plan out this study day.',
                    action: FilledButton.icon(
                      onPressed: _openAddActivity,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Activity'),
                    ),
                  ),
                )
              else if (_viewMode == _DailyViewMode.timeline)
                Column(
                  children: [
                    for (var i = 0; i < visibleActivities.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingSm),
                      _ActivityCard(
                        activity: visibleActivities[i],
                        onToggle: () async {
                          final wasDone = visibleActivities[i].isCompleted;
                          await ref
                              .read(dailyActivitiesProvider.notifier)
                              .toggleCompleted(visibleActivities[i].id);
                          final user = ref.read(authProvider).currentUser;
                          if (!wasDone && user != null) {
                            await ref
                                .read(pointsLedgerProvider.notifier)
                                .awardPoints(
                                  studentId: user.id,
                                  studentName: user.fullName,
                                  reason: PointAwardReason.activityCompleted,
                                  description:
                                      'Finished "${visibleActivities[i].title}"',
                                );
                            if (context.mounted) {
                              showPointsAwardedSnackBar(
                                context,
                                points: PointAwardReason
                                    .activityCompleted.defaultPoints,
                                message: 'Activity completed!',
                              );
                            }
                          }
                        },
                        onEdit: () => _openEditActivity(visibleActivities[i]),
                        onDelete: () => _confirmDelete(visibleActivities[i]),
                      ),
                    ],
                  ],
                )
              else
                _buildGroupedBySubject(context, visibleActivities),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroupedBySubject(
    BuildContext context,
    List<DailyActivity> activities,
  ) {
    final theme = Theme.of(context);
    final grouped = <String, List<DailyActivity>>{};
    for (final act in activities) {
      grouped.putIfAbsent(act.subjectId, () => []).add(act);
    }

    final orderedSubjects = SubjectCatalog.all
        .where((s) => grouped.containsKey(s.id))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var s = 0; s < orderedSubjects.length; s++) ...[
          if (s > 0) const SizedBox(height: AppConstants.spacingMd),
          Builder(
            builder: (context) {
              final subject = orderedSubjects[s];
              final items = grouped[subject.id]!;
              final totalMins = items.fold<int>(
                0,
                (sum, a) => sum + a.durationMinutes,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(subject.icon, color: subject.accentColor, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          subject.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${items.length} • ${_formatMinutes(totalMins)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: subject.accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spacingSm),
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppConstants.spacingSm),
                    _ActivityCard(
                      activity: items[i],
                      onToggle: () => ref
                          .read(dailyActivitiesProvider.notifier)
                          .toggleCompleted(items[i].id),
                      onEdit: () => _openEditActivity(items[i]),
                      onDelete: () => _confirmDelete(items[i]),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.activity,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final DailyActivity activity;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final subject = activity.subject;
    final accent = subject?.accentColor ?? activity.type.color;

    return SectionCard(
      onTap: onToggle,
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingSm,
        vertical: 10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: activity.isCompleted,
            onChanged: (_) => onToggle(),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      activity.timeLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        activity.durationLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  activity.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    decoration: activity.isCompleted
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    color: activity.isCompleted
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.24 : 0.11),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            subject?.icon ?? Icons.menu_book_rounded,
                            size: 12,
                            color: accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            subject?.name ?? activity.subjectId,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: isDark ? Colors.white : accent,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: activity.type.color.withValues(
                          alpha: isDark ? 0.22 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        activity.type.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark ? Colors.white : activity.type.color,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                if (activity.notes.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    activity.notes,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit activity',
            visualDensity: VisualDensity.compact,
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 19),
          ),
          IconButton(
            tooltip: 'Delete activity',
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }
}
