import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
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
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Displays all members of a Study Circle with searchable profiles and group info.
class CircleMembersScreen extends ConsumerStatefulWidget {
  const CircleMembersScreen({
    super.key,
    required this.circleId,
  });

  final String circleId;

  @override
  ConsumerState<CircleMembersScreen> createState() =>
      _CircleMembersScreenState();
}

class _CircleMembersScreenState extends ConsumerState<CircleMembersScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final circles = ref.watch(circlesProvider);
    final user = ref.watch(authProvider).currentUser;
    final authRepository = ref.watch(authRepositoryProvider);

    StudyCircle? circle;
    for (final item in circles) {
      if (item.id == widget.circleId) {
        circle = item;
        break;
      }
    }

    if (circle == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group Members')),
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
    final allMembers = MemberProfileDirectory.resolveMembers(
      circle: resolvedCircle,
      currentUser: user,
      authRepository: authRepository,
    );

    final query = _searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? allMembers
        : allMembers.where((member) {
            return member.fullName.toLowerCase().contains(query) ||
                member.department.toLowerCase().contains(query) ||
                member.yearLevel.toLowerCase().contains(query) ||
                member.bio.toLowerCase().contains(query);
          }).toList();

    final fillRatio = resolvedCircle.maxMembers == 0
        ? 0.0
        : (resolvedCircle.memberCount / resolvedCircle.maxMembers)
            .clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Members'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              AppConstants.spacingXl,
            ),
            children: [
              // Group information summary card.
              SectionCard(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            subject?.icon ?? Icons.groups_rounded,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                resolvedCircle.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${subject?.name ?? resolvedCircle.subjectId} • '
                                '${resolvedCircle.classBadge}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            resolvedCircle.meetingSchedule,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${resolvedCircle.memberCount}/${resolvedCircle.maxMembers} members',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: fillRatio,
                        minHeight: 6,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Search members field.
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Search members by name or department...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              Text(
                '${filtered.length} ${filtered.length == 1 ? 'Member' : 'Members'}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.spacingXl,
                  ),
                  child: Center(
                    child: Text(
                      'No members match your search.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingSm),
                      _MemberDirectoryCard(
                        member: filtered[i],
                        accentColor: accent,
                        onTap: () => showMemberProfileSheet(
                          context,
                          member: filtered[i],
                          circle: resolvedCircle,
                        ),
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

class _MemberDirectoryCard extends StatelessWidget {
  const _MemberDirectoryCard({
    required this.member,
    required this.accentColor,
    required this.onTap,
  });

  final CircleMemberProfile member;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final subjects =
        SubjectCatalog.resolveIds(member.selectedSubjects).take(3).toList();

    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileAvatar(
            initials: member.initials,
            photoBytes: member.photoBytes,
            radius: 26,
            showBorder: false,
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
                        member.displayName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (member.isHost)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFD97706).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Host',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: const Color(0xFFD97706),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${member.department} • ${member.yearLevel}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (member.bio.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    member.bio,
                    style: theme.textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (subjects.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final subject in subjects)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: subject.accentColor.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                subject.icon,
                                size: 12,
                                color: subject.accentColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                subject.name,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: subject.accentColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
