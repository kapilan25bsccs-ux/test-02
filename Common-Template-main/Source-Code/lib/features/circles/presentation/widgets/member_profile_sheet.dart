import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/features/circles/domain/models/circle_member_profile.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';
import 'package:study_circle/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';
import 'package:study_circle/features/subjects/presentation/widgets/subject_card.dart';

/// Shows a rich modal bottom sheet with a Study Circle member's profile and group info.
Future<void> showMemberProfileSheet(
  BuildContext context, {
  required CircleMemberProfile member,
  required StudyCircle circle,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _MemberProfileSheetContent(
      member: member,
      circle: circle,
    ),
  );
}

class _MemberProfileSheetContent extends StatelessWidget {
  const _MemberProfileSheetContent({
    required this.member,
    required this.circle,
  });

  final CircleMemberProfile member;
  final StudyCircle circle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final subject = circle.subject;
    final accent = subject?.accentColor ?? colorScheme.primary;
    final resolvedSubjects = SubjectCatalog.resolveIds(member.selectedSubjects);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.spacingLg,
          AppConstants.spacingXs,
          AppConstants.spacingLg,
          AppConstants.spacingLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: Avatar, name, role badge, department & year.
            Column(
              children: [
                ProfileAvatar(
                  initials: member.initials,
                  photoBytes: member.photoBytes,
                  radius: 40,
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Text(
                  member.displayName,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    _RolePill(
                      label: member.isHost ? 'Group Host' : 'Member',
                      color: member.isHost
                          ? const Color(0xFFD97706)
                          : accent,
                    ),
                    _RolePill(
                      label: '${member.department} • ${member.yearLevel}',
                      color: colorScheme.secondary,
                    ),
                  ],
                ),
                if (member.university.isNotEmpty || member.studentId.isNotEmpty) ...[
                  const SizedBox(height: AppConstants.spacingSm),
                  Text(
                    [
                      if (member.university.isNotEmpty) member.university,
                      if (member.studentId.isNotEmpty) 'ID: ${member.studentId}',
                    ].join(' • '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppConstants.spacingLg),
            // Group membership summary card.
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(color: accent.withValues(alpha: 0.28)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      subject?.icon ?? Icons.groups_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          circle.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${circle.classBadge} • ${circle.meetingSchedule}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            // About section.
            Text(
              'About',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppConstants.spacingXs),
            Text(
              member.bio.isNotEmpty
                  ? member.bio
                  : 'No bio added yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontStyle: member.bio.isEmpty
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
            if (resolvedSubjects.isNotEmpty) ...[
              const SizedBox(height: AppConstants.spacingMd),
              Text(
                'Subjects',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingSm,
                children: [
                  for (final sub in resolvedSubjects)
                    SelectedSubjectChip(subject: sub),
                ],
              ),
            ],
            if (member.interests.isNotEmpty) ...[
              const SizedBox(height: AppConstants.spacingMd),
              Text(
                'Study Interests',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingSm,
                children: [
                  for (final interest in member.interests)
                    Chip(
                      label: Text(interest),
                      side: BorderSide.none,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppConstants.spacingLg),
            if (member.isCurrentUser)
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(AppRoutes.editProfile);
                },
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Edit My Profile'),
              )
            else
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
          ],
        ),
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.24 : 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isDark ? Colors.white : color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
