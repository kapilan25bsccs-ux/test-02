import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/sessions/domain/models/group_session.dart';
import 'package:study_circle/features/sessions/presentation/providers/sessions_provider.dart';
import 'package:study_circle/features/sessions/presentation/widgets/session_form_sheet.dart';

enum _SessionFilter { upcoming, attending, past }

/// Displays scheduled study circle sessions with date/time scheduling, RSVP, and circle filters.
class GroupSessionsScreen extends ConsumerStatefulWidget {
  const GroupSessionsScreen({
    super.key,
    this.initialCircleId,
  });

  final String? initialCircleId;

  @override
  ConsumerState<GroupSessionsScreen> createState() =>
      _GroupSessionsScreenState();
}

class _GroupSessionsScreenState extends ConsumerState<GroupSessionsScreen> {
  _SessionFilter _filter = _SessionFilter.upcoming;
  String? _selectedCircleId;

  @override
  void initState() {
    super.initState();
    _selectedCircleId = widget.initialCircleId;
  }

  Future<void> _openCreateSession() async {
    final user = ref.read(authProvider).currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to schedule a session.')),
      );
      return;
    }

    final result = await showSessionFormSheet(
      context,
      defaultCircleId: _selectedCircleId,
    );
    if (result == null || !mounted) return;

    await ref.read(sessionsProvider.notifier).createSession(
          circleId: result.circleId,
          title: result.title,
          description: result.description,
          scheduledAt: result.scheduledAt,
          durationMinutes: result.durationMinutes,
          locationOrLink: result.locationOrLink,
          creatorId: user.id,
          creatorName: user.fullName,
        );

    await ref.read(pointsLedgerProvider.notifier).awardPoints(
          studentId: user.id,
          studentName: user.fullName,
          reason: PointAwardReason.sessionHosted,
          description: 'Scheduled session "${result.title}"',
        );

    if (mounted) {
      setState(() => _filter = _SessionFilter.upcoming);
      showPointsAwardedSnackBar(
        context,
        points: PointAwardReason.sessionHosted.defaultPoints,
        message: 'Scheduled "${result.title}"!',
      );
    }
  }

  Future<void> _openEditSession(GroupSession session, String userId) async {
    final result = await showSessionFormSheet(
      context,
      existingSession: session,
    );
    if (result == null || !mounted) return;

    await ref.read(sessionsProvider.notifier).updateSession(
          id: session.id,
          circleId: result.circleId,
          title: result.title,
          description: result.description,
          scheduledAt: result.scheduledAt,
          durationMinutes: result.durationMinutes,
          locationOrLink: result.locationOrLink,
          userId: userId,
        );

    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Updated "${result.title}"')),
        );
    }
  }

  Future<void> _confirmCancel(GroupSession session, String userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Session?'),
        content: Text('Cancel "${session.title}" for the study circle?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Cancel Session'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await ref.read(sessionsProvider.notifier).deleteSession(
          sessionId: session.id,
          userId: userId,
        );
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Cancelled "${session.title}"')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sessions = ref.watch(sessionsProvider);
    final circles = ref.watch(circlesProvider);
    final user = ref.watch(authProvider).currentUser;

    final circleMap = {for (final c in circles) c.id: c};

    final circleFiltered = _selectedCircleId == null
        ? sessions
        : sessions.where((s) => s.circleId == _selectedCircleId).toList();

    final upcomingCount = circleFiltered.where((s) => !s.isPast).length;
    final attendingCount =
        circleFiltered.where((s) => s.isAttending(user?.id)).length;
    final pastCount = circleFiltered.where((s) => s.isPast).length;

    final visible = circleFiltered.where((session) {
      return switch (_filter) {
        _SessionFilter.upcoming => !session.isPast,
        _SessionFilter.attending => session.isAttending(user?.id),
        _SessionFilter.past => session.isPast,
      };
    }).toList();

    if (_filter == _SessionFilter.past) {
      visible.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Sessions'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingSm),
            child: TextButton.icon(
              onPressed: _openCreateSession,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Schedule'),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateSession,
        icon: const Icon(Icons.event_available_rounded),
        label: const Text('Schedule Session'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              96,
            ),
            children: [
              // View tab selector.
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<_SessionFilter>(
                  segments: [
                    ButtonSegment(
                      value: _SessionFilter.upcoming,
                      label: Text('Upcoming ($upcomingCount)'),
                    ),
                    ButtonSegment(
                      value: _SessionFilter.attending,
                      label: Text('Going ($attendingCount)'),
                    ),
                    ButtonSegment(
                      value: _SessionFilter.past,
                      label: Text('Past ($pastCount)'),
                    ),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (selection) {
                    setState(() => _filter = selection.first);
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Circle filter chips.
              Text(
                'Filter by Study Circle',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppConstants.spacingXs),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: circles.length + 1,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppConstants.spacingSm),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ChoiceChip(
                        label: const Text('All Circles'),
                        selected: _selectedCircleId == null,
                        onSelected: (_) =>
                            setState(() => _selectedCircleId = null),
                      );
                    }
                    final circle = circles[index - 1];
                    final isSelected = _selectedCircleId == circle.id;
                    return ChoiceChip(
                      avatar: Icon(
                        circle.subject?.icon ?? Icons.groups_rounded,
                        size: 16,
                        color: isSelected
                            ? colorScheme.onSecondaryContainer
                            : (circle.subject?.accentColor ??
                                colorScheme.primary),
                      ),
                      label: Text(circle.name),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          _selectedCircleId = isSelected ? null : circle.id;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.spacingLg,
                  ),
                  child: EmptyStateView(
                    icon: Icons.event_busy_rounded,
                    title: _filter == _SessionFilter.attending
                        ? 'No Sessions RSVP’d Yet'
                        : _filter == _SessionFilter.past
                            ? 'No Past Sessions'
                            : 'No Upcoming Sessions',
                    message:
                        'Schedule a study session with a date and time for your group.',
                    action: FilledButton.icon(
                      onPressed: _openCreateSession,
                      icon: const Icon(Icons.event_available_rounded),
                      label: const Text('Schedule Session'),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < visible.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingMd),
                      _SessionCard(
                        session: visible[i],
                        circle: circleMap[visible[i].circleId],
                        isAttending: visible[i].isAttending(user?.id),
                        isHost: visible[i].isHost(user?.id),
                        onTap: () => context.push(
                          AppRoutes.sessionDetailPath(visible[i].id),
                        ),
                        onToggleRsvp: user == null
                            ? null
                            : () async {
                                final wasGoing =
                                    visible[i].isAttending(user.id);
                                await ref
                                    .read(sessionsProvider.notifier)
                                    .toggleRsvp(
                                      sessionId: visible[i].id,
                                      userId: user.id,
                                    );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context)
                                    ..clearSnackBars()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          wasGoing
                                              ? 'Removed RSVP'
                                              : 'RSVP confirmed for "${visible[i].title}"!',
                                        ),
                                      ),
                                    );
                                }
                              },
                        onEdit: user != null && visible[i].isHost(user.id)
                            ? () => _openEditSession(visible[i], user.id)
                            : null,
                        onCancel: user != null && visible[i].isHost(user.id)
                            ? () => _confirmCancel(visible[i], user.id)
                            : null,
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

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.session,
    required this.circle,
    required this.isAttending,
    required this.isHost,
    required this.onTap,
    required this.onToggleRsvp,
    this.onEdit,
    this.onCancel,
  });

  final GroupSession session;
  final StudyCircle? circle;
  final bool isAttending;
  final bool isHost;
  final VoidCallback onTap;
  final VoidCallback? onToggleRsvp;
  final VoidCallback? onEdit;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final subject = circle?.subject;
    final accent = session.isPast
        ? colorScheme.outline
        : (subject?.accentColor ?? colorScheme.primary);

    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Calendar date badge.
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.24 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      session.monthBadge,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      session.dayBadge,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: isDark ? Colors.white : accent,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            session.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isHost && onEdit != null)
                          IconButton(
                            tooltip: 'Edit session',
                            visualDensity: VisualDensity.compact,
                            onPressed: onEdit,
                            icon: const Icon(Icons.edit_outlined, size: 19),
                          ),
                        if (isHost && onCancel != null)
                          IconButton(
                            tooltip: 'Cancel session',
                            visualDensity: VisualDensity.compact,
                            onPressed: onCancel,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      circle?.name ?? 'Study Circle',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${session.dateLabel} • ${session.timeRangeLabel} (${session.durationLabel})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (session.description.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              session.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: AppConstants.spacingMd),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  session.locationOrLink,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (session.reminderEnabled && !session.isPast)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        size: 13,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        session.reminderLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: const Color(0xFFD97706),
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingSm),
          Row(
            children: [
              Icon(
                Icons.people_outline_rounded,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                '${session.attendeeCount} going • Host: ${session.createdByName}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              if (!session.isPast && onToggleRsvp != null)
                isAttending
                    ? OutlinedButton.icon(
                        onPressed: onToggleRsvp,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: accent,
                          side: BorderSide(color: accent.withValues(alpha: 0.6)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 17),
                        label: const Text('Going'),
                      )
                    : FilledButton.icon(
                        onPressed: onToggleRsvp,
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        icon: const Icon(
                          Icons.event_available_rounded,
                          size: 17,
                        ),
                        label: const Text('RSVP'),
                      ),
            ],
          ),
        ],
      ),
    );
  }
}
