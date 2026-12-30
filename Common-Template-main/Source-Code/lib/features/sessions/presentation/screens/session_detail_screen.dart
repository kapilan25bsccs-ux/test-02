import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/domain/models/circle_member_profile.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/circles/presentation/widgets/member_profile_sheet.dart';
import 'package:study_circle/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:study_circle/features/sessions/domain/models/group_session.dart';
import 'package:study_circle/features/sessions/presentation/providers/sessions_provider.dart';
import 'package:study_circle/features/sessions/presentation/widgets/session_form_sheet.dart';

/// Detailed view for a scheduled [GroupSession] with interactive reminders,
/// countdown status, full schedule info, agenda, and attendee roster.
class SessionDetailScreen extends ConsumerWidget {
  const SessionDetailScreen({
    super.key,
    required this.sessionId,
  });

  final String sessionId;

  Future<void> _editSession(
    BuildContext context,
    WidgetRef ref,
    GroupSession session,
    String userId,
  ) async {
    final result = await showSessionFormSheet(
      context,
      existingSession: session,
    );
    if (result == null || !context.mounted) return;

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

    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Updated "${result.title}"')),
        );
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    GroupSession session,
    String userId,
  ) async {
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

    if (confirmed != true || !context.mounted) return;

    await ref.read(sessionsProvider.notifier).deleteSession(
          sessionId: session.id,
          userId: userId,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Cancelled "${session.title}"')),
        );
      context.pop();
    }
  }

  Future<void> _toggleReminder(
    BuildContext context,
    WidgetRef ref,
    GroupSession session,
    bool enabled, {
    int? minutesBefore,
  }) async {
    await ref.read(sessionsProvider.notifier).updateReminder(
          sessionId: session.id,
          enabled: enabled,
          minutesBefore: minutesBefore,
        );

    if (context.mounted) {
      final label =
          formatReminderLeadTime(minutesBefore ?? session.reminderMinutesBefore);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              enabled ? 'Reminder set for $label' : 'Reminder turned off',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sessions = ref.watch(sessionsProvider);
    final circles = ref.watch(circlesProvider);
    final user = ref.watch(authProvider).currentUser;
    final authRepository = ref.watch(authRepositoryProvider);

    GroupSession? session;
    for (final s in sessions) {
      if (s.id == sessionId) {
        session = s;
        break;
      }
    }

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Session Details')),
        body: const EmptyStateView(
          icon: Icons.event_busy_rounded,
          title: 'Session Not Found',
          message: 'This session may have been cancelled or removed.',
        ),
      );
    }

    final resolved = session;
    StudyCircle? circle;
    for (final c in circles) {
      if (c.id == resolved.circleId) {
        circle = c;
        break;
      }
    }

    final subject = circle?.subject;
    final accent = resolved.isPast
        ? colorScheme.outline
        : (subject?.accentColor ?? colorScheme.primary);
    final isHost = resolved.isHost(user?.id);
    final isAttending = resolved.isAttending(user?.id);

    // Resolve attendees safely into member profile models when circle exists.
    final attendees = circle != null
        ? MemberProfileDirectory.resolveMembers(
            circle: circle.copyWith(memberIds: resolved.attendeeIds),
            currentUser: user,
            authRepository: authRepository,
          )
        : const <CircleMemberProfile>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Details'),
        actions: [
          if (isHost && user != null) ...[
            IconButton(
              tooltip: 'Edit session',
              onPressed: () => _editSession(context, ref, resolved, user.id),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Cancel session',
              onPressed: () => _confirmCancel(context, ref, resolved, user.id),
              icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    AppConstants.spacingSm,
                    AppConstants.spacingMd,
                    AppConstants.spacingLg,
                  ),
                  children: [
                    // Hero banner with date badge and live countdown.
                    Container(
                      padding: const EdgeInsets.all(AppConstants.spacingLg),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [accent, accent.withValues(alpha: 0.76)],
                        ),
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusXl,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 60,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      resolved.monthBadge,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      resolved.dayBadge,
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.20),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.timer_outlined,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      resolved.countdownLabel,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppConstants.spacingMd),
                          Text(
                            resolved.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingXs),
                          Text(
                            circle?.name ?? 'Study Circle',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingSm),
                          Wrap(
                            spacing: AppConstants.spacingSm,
                            runSpacing: AppConstants.spacingXs,
                            children: [
                              if (isAttending) const _HeroPill(label: 'Going'),
                              if (isHost) const _HeroPill(label: 'Host'),
                              if (resolved.reminderEnabled && !resolved.isPast)
                                _HeroPill(
                                  label: 'Reminder: ${resolved.reminderLabel}',
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Due-soon reminder alert banner.
                    if (resolved.isReminderDue) ...[
                      const SizedBox(height: AppConstants.spacingMd),
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingMd),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFD97706).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusLg,
                          ),
                          border: Border.all(
                            color: const Color(0xFFD97706)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.notifications_active_rounded,
                              color: Color(0xFFD97706),
                            ),
                            const SizedBox(width: AppConstants.spacingSm),
                            Expanded(
                              child: Text(
                                'Reminder active — this session ${resolved.countdownLabel.toLowerCase()}!',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppConstants.spacingMd),
                    // Reminders configuration card.
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            secondary: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: (resolved.reminderEnabled
                                        ? const Color(0xFFD97706)
                                        : colorScheme.outline)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                resolved.reminderEnabled
                                    ? Icons.notifications_active_rounded
                                    : Icons.notifications_off_outlined,
                                color: resolved.reminderEnabled
                                    ? const Color(0xFFD97706)
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                            title: Text(
                              'Session Reminder',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              resolved.isPast
                                  ? 'Session has already ended'
                                  : resolved.reminderEnabled
                                      ? 'Alert on ${resolved.reminderTimeFormatted}'
                                      : 'Turn on to get reminded before start',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            value: resolved.reminderEnabled && !resolved.isPast,
                            onChanged: resolved.isPast
                                ? null
                                : (enabled) => _toggleReminder(
                                      context,
                                      ref,
                                      resolved,
                                      enabled,
                                    ),
                          ),
                          if (resolved.reminderEnabled && !resolved.isPast) ...[
                            const Divider(height: 1),
                            const SizedBox(height: AppConstants.spacingSm),
                            Text(
                              'Remind me',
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
                                for (final mins in kReminderPresetsMinutes)
                                  ChoiceChip(
                                    label: Text(formatReminderLeadTime(mins)),
                                    selected:
                                        resolved.reminderMinutesBefore == mins,
                                    onSelected: (_) => _toggleReminder(
                                      context,
                                      ref,
                                      resolved,
                                      true,
                                      minutesBefore: mins,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Full schedule & location details card.
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Schedule & Details',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingSm),
                          _DetailRow(
                            icon: Icons.calendar_today_rounded,
                            color: accent,
                            label: 'Date',
                            value: resolved.dateLabel,
                          ),
                          const Divider(height: 1),
                          _DetailRow(
                            icon: Icons.schedule_rounded,
                            color: accent,
                            label: 'Time & Duration',
                            value:
                                '${resolved.timeRangeLabel} (${resolved.durationLabel})',
                          ),
                          const Divider(height: 1),
                          _DetailRow(
                            icon: Icons.location_on_outlined,
                            color: accent,
                            label: 'Location / Meeting Link',
                            value: resolved.locationOrLink,
                          ),
                          const Divider(height: 1),
                          _DetailRow(
                            icon: Icons.person_outline_rounded,
                            color: accent,
                            label: 'Hosted By',
                            value: resolved.createdByName,
                          ),
                          if (circle != null) ...[
                            const Divider(height: 1),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              onTap: () => context.push(
                                AppRoutes.circleDetailPath(circle!.id),
                              ),
                              leading: Icon(
                                subject?.icon ?? Icons.groups_rounded,
                                color: accent,
                                size: 20,
                              ),
                              title: Text(
                                'Study Circle',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              subtitle: Text(
                                '${circle.name} • ${circle.classBadge}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right_rounded,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (resolved.description.isNotEmpty) ...[
                      const SizedBox(height: AppConstants.spacingMd),
                      SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Agenda & Notes',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                            Text(
                              resolved.description,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppConstants.spacingMd),
                    // Attendees list card.
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Attendees Going',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: AppConstants.spacingSm),
                              Text(
                                '${resolved.attendeeCount}',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppConstants.spacingSm),
                          if (attendees.isEmpty)
                            Text(
                              'No RSVPs yet. Be the first to join this session!',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            )
                          else
                            for (var i = 0; i < attendees.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                onTap: circle != null
                                    ? () => showMemberProfileSheet(
                                          context,
                                          member: attendees[i],
                                          circle: circle!,
                                        )
                                    : null,
                                leading: ProfileAvatar(
                                  initials: attendees[i].initials,
                                  photoBytes: attendees[i].photoBytes,
                                  radius: 20,
                                  showBorder: false,
                                ),
                                title: Text(
                                  attendees[i].displayName,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${attendees[i].department} • ${attendees[i].yearLevel}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: attendees[i].id == resolved.createdById
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFD97706)
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          'Host',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: const Color(0xFFD97706),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                            ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Sticky bottom RSVP bar.
          if (user != null && !resolved.isPast)
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingMd,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isAttending
                                      ? "You're going!"
                                      : 'Join this session?',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  resolved.reminderEnabled
                                      ? 'Reminder: ${resolved.reminderLabel}'
                                      : '${resolved.attendeeCount} students going',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          if (isAttending)
                            OutlinedButton.icon(
                              onPressed: () async {
                                await ref
                                    .read(sessionsProvider.notifier)
                                    .toggleRsvp(
                                      sessionId: resolved.id,
                                      userId: user.id,
                                    );
                              },
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: const Text('Going'),
                            )
                          else
                            FilledButton.icon(
                              onPressed: () async {
                                await ref
                                    .read(sessionsProvider.notifier)
                                    .toggleRsvp(
                                      sessionId: resolved.id,
                                      userId: user.id,
                                    );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(
                                Icons.event_available_rounded,
                                size: 18,
                              ),
                              label: const Text('RSVP'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
