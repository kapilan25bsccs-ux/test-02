import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/data/circles_repository.dart';
import 'package:study_circle/features/circles/domain/models/circle_member_profile.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';
import 'package:study_circle/features/circles/presentation/providers/chat_provider.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/circles/presentation/widgets/member_profile_sheet.dart';
import 'package:study_circle/features/notes/presentation/providers/notes_provider.dart';
import 'package:study_circle/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:study_circle/features/sessions/presentation/providers/sessions_provider.dart';

/// Displays complete details, schedule, member roster, and join/leave controls
/// for a single [StudyCircle].
class CircleDetailScreen extends ConsumerWidget {
  const CircleDetailScreen({
    super.key,
    required this.circleId,
  });

  final String circleId;

  Future<void> _toggleMembership(
    BuildContext context,
    WidgetRef ref,
    StudyCircle circle,
    String userId,
  ) async {
    final wasMember = circle.isMember(userId);
    try {
      await ref.read(circlesProvider.notifier).toggleMembership(
            circleId: circle.id,
            userId: userId,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                wasMember
                    ? 'You left "${circle.name}"'
                    : 'Welcome! You joined "${circle.name}"',
              ),
            ),
          );
      }
    } on CircleException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    StudyCircle circle,
    String userId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Study Circle?'),
        content: Text(
          'This will permanently remove "${circle.name}" from this device.',
        ),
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

    if (confirmed != true || !context.mounted) return;

    await ref.read(circlesProvider.notifier).deleteCircle(
          circleId: circle.id,
          userId: userId,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${circle.name}"')),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final circles = ref.watch(circlesProvider);
    final user = ref.watch(authProvider).currentUser;
    final authRepository = ref.watch(authRepositoryProvider);
    final chatMessages = ref.watch(chatProvider)[circleId] ?? const [];
    final circleNotes = ref
        .watch(notesProvider)
        .where((n) => n.circleId == circleId)
        .toList();
    final upcomingSessions = ref
        .watch(sessionsProvider)
        .where((s) => s.circleId == circleId && !s.isPast)
        .toList();

    StudyCircle? circle;
    for (final item in circles) {
      if (item.id == circleId) {
        circle = item;
        break;
      }
    }

    if (circle == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group Details')),
        body: const EmptyStateView(
          icon: Icons.group_off_rounded,
          title: 'Study Circle Not Found',
          message: 'This study group may have been removed.',
        ),
      );
    }

    final resolvedCircle = circle;
    final subject = resolvedCircle.subject;
    final accent = subject?.accentColor ?? colorScheme.primary;
    final members = MemberProfileDirectory.resolveMembers(
      circle: resolvedCircle,
      currentUser: user,
      authRepository: authRepository,
    );
    final isMember = resolvedCircle.isMember(user?.id);
    final isCreator = resolvedCircle.isCreator(user?.id);
    final fillRatio = resolvedCircle.maxMembers == 0
        ? 0.0
        : (resolvedCircle.memberCount / resolvedCircle.maxMembers)
            .clamp(0.0, 1.0);

    final createdDate = resolvedCircle.createdAt;
    final formattedDate =
        '${createdDate.day}/${createdDate.month}/${createdDate.year}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Details'),
        actions: [
          if (isCreator && user != null)
            IconButton(
              tooltip: 'Delete group',
              onPressed: () =>
                  _confirmDelete(context, ref, resolvedCircle, user.id),
              icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    AppConstants.spacingSm,
                    AppConstants.spacingMd,
                    AppConstants.spacingLg,
                  ),
                  children: [
                    // Subject-themed hero banner.
                    Container(
                      padding: const EdgeInsets.all(AppConstants.spacingLg),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            accent,
                            accent.withValues(alpha: 0.76),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusXl,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.20),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  subject?.icon ?? Icons.groups_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.20),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isMember
                                          ? Icons.check_circle_rounded
                                          : resolvedCircle.isFull
                                              ? Icons.lock_rounded
                                              : Icons.event_seat_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      isMember
                                          ? 'Joined'
                                          : resolvedCircle.isFull
                                              ? 'Full'
                                              : '${resolvedCircle.spotsRemaining} spots left',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppConstants.spacingMd),
                          Text(
                            resolvedCircle.name,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingSm),
                          Wrap(
                            spacing: AppConstants.spacingSm,
                            runSpacing: AppConstants.spacingSm,
                            children: [
                              _HeroPill(
                                label: subject?.name ?? resolvedCircle.subjectId,
                              ),
                              _HeroPill(label: resolvedCircle.classBadge),
                              if (isCreator) const _HeroPill(label: 'Host'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Description card.
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'About This Group',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingSm),
                          Text(
                            resolvedCircle.description,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Group details & schedule card.
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Session & Details',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingSm),
                          _InfoRow(
                            icon: Icons.schedule_rounded,
                            color: accent,
                            label: 'Meeting Schedule',
                            value: resolvedCircle.meetingSchedule,
                          ),
                          const Divider(height: 1),
                          _InfoRow(
                            icon: Icons.school_outlined,
                            color: accent,
                            label: 'Class / Year Level',
                            value: resolvedCircle.classLevel,
                          ),
                          if (resolvedCircle.sectionLabel.isNotEmpty) ...[
                            const Divider(height: 1),
                            _InfoRow(
                              icon: Icons.tag_rounded,
                              color: accent,
                              label: 'Course / Section Code',
                              value: resolvedCircle.sectionLabel,
                            ),
                          ],
                          const Divider(height: 1),
                          _InfoRow(
                            icon: Icons.person_outline_rounded,
                            color: accent,
                            label: 'Group Host',
                            value: resolvedCircle.createdByName,
                          ),
                          const Divider(height: 1),
                          _InfoRow(
                            icon: Icons.calendar_today_outlined,
                            color: accent,
                            label: 'Created On',
                            value: formattedDate,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Group Chat preview card.
                    SectionCard(
                      onTap: () => context.push(
                        AppRoutes.circleChatPath(resolvedCircle.id),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.forum_rounded,
                              color: accent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Group Chat (${chatMessages.length})',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  chatMessages.isNotEmpty
                                      ? '${chatMessages.last.senderName}: ${chatMessages.last.text}'
                                      : 'Start a conversation with your study group',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Shared Notes preview card.
                    SectionCard(
                      onTap: () => context.push(
                        AppRoutes.notesForCirclePath(resolvedCircle.id),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.auto_stories_rounded,
                              color: accent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Shared Notes (${circleNotes.length})',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  circleNotes.isNotEmpty
                                      ? 'Latest: ${circleNotes.first.title}'
                                      : 'Upload and share notes with this group',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Scheduled Group Sessions preview card.
                    SectionCard(
                      onTap: () => context.push(
                        AppRoutes.sessionsForCirclePath(resolvedCircle.id),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.event_available_rounded,
                              color: accent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Group Sessions (${upcomingSessions.length})',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  upcomingSessions.isNotEmpty
                                      ? '${upcomingSessions.first.title} • ${upcomingSessions.first.dateLabel}'
                                      : 'Schedule a study session with date & time',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Capacity & Members card.
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Members',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: AppConstants.spacingSm),
                              Text(
                                '${resolvedCircle.memberCount}/${resolvedCircle.maxMembers}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () => context.push(
                                  AppRoutes.circleMembersPath(
                                    resolvedCircle.id,
                                  ),
                                ),
                                child: const Text('View All'),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppConstants.spacingXs),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: fillRatio,
                              minHeight: 8,
                              backgroundColor:
                                  colorScheme.surfaceContainerHighest,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(accent),
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingSm),
                          Text(
                            'Tap any member to view their student profile.',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingXs),
                          for (var i = 0; i < members.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              onTap: () => showMemberProfileSheet(
                                context,
                                member: members[i],
                                circle: resolvedCircle,
                              ),
                              leading: ProfileAvatar(
                                initials: members[i].initials,
                                photoBytes: members[i].photoBytes,
                                radius: 22,
                                showBorder: false,
                              ),
                              title: Text(
                                members[i].displayName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${members[i].department} • ${members[i].yearLevel}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (members[i].isHost)
                                    Container(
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
                                    ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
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
          // Sticky bottom Join / Leave bar.
          if (user != null)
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
                    constraints: const BoxConstraints(maxWidth: 720),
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
                                  isMember
                                      ? "You're in this group"
                                      : resolvedCircle.isFull
                                          ? 'Group is full'
                                          : '${resolvedCircle.spotsRemaining} spots available',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  resolvedCircle.meetingSchedule,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          if (isMember)
                            OutlinedButton.icon(
                              onPressed: () => _toggleMembership(
                                context,
                                ref,
                                resolvedCircle,
                                user.id,
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colorScheme.error,
                                side: BorderSide(
                                  color:
                                      colorScheme.error.withValues(alpha: 0.5),
                                ),
                              ),
                              icon: const Icon(
                                Icons.exit_to_app_rounded,
                                size: 18,
                              ),
                              label: const Text('Leave Group'),
                            )
                          else
                            FilledButton.icon(
                              onPressed: resolvedCircle.isFull
                                  ? null
                                  : () => _toggleMembership(
                                        context,
                                        ref,
                                        resolvedCircle,
                                        user.id,
                                      ),
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: Colors.white,
                              ),
                              icon: Icon(
                                resolvedCircle.isFull
                                    ? Icons.lock_outline_rounded
                                    : Icons.group_add_rounded,
                                size: 18,
                              ),
                              label: Text(
                                resolvedCircle.isFull
                                    ? 'Group Full'
                                    : 'Join Study Circle',
                              ),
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
        color: Colors.white.withValues(alpha: 0.18),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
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
