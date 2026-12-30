import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';

/// Displays a study circle with subject icon, class badge, capacity, and actions.
class StudyCircleCard extends StatelessWidget {
  const StudyCircleCard({
    super.key,
    required this.circle,
    required this.isMember,
    required this.isCreator,
    required this.onToggleMembership,
    this.onTap,
    this.onChatTap,
    this.onDelete,
  });

  final StudyCircle circle;
  final bool isMember;
  final bool isCreator;
  final VoidCallback onToggleMembership;
  final VoidCallback? onTap;
  final VoidCallback? onChatTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final subject = circle.subject;
    final accent = subject?.accentColor ?? colorScheme.primary;
    final fillRatio = circle.maxMembers == 0
        ? 0.0
        : (circle.memberCount / circle.maxMembers).clamp(0.0, 1.0);

    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Subject icon badge.
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withValues(alpha: isDark ? 0.30 : 0.18),
                      accent.withValues(alpha: isDark ? 0.18 : 0.09),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  subject?.icon ?? Icons.groups_rounded,
                  color: accent,
                  size: 24,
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
                            circle.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isCreator && onDelete != null)
                          IconButton(
                            tooltip: 'Delete group',
                            visualDensity: VisualDensity.compact,
                            onPressed: onDelete,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _MiniBadge(
                          label: subject?.name ?? circle.subjectId,
                          color: accent,
                          isDark: isDark,
                        ),
                        _MiniBadge(
                          label: circle.classBadge,
                          color: colorScheme.secondary,
                          isDark: isDark,
                        ),
                        if (isCreator)
                          _MiniBadge(
                            label: 'Host',
                            color: const Color(0xFFD97706),
                            isDark: isDark,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Text(
            circle.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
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
                  circle.meetingSchedule,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  circle.createdByName,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      circle.isFull
                          ? '${circle.memberCount}/${circle.maxMembers} members • Full'
                          : '${circle.memberCount}/${circle.maxMembers} members • ${circle.spotsRemaining} left',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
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
              const SizedBox(width: AppConstants.spacingMd),
              if (isMember) ...[
                if (onChatTap != null) ...[
                  IconButton.filledTonal(
                    tooltip: 'Open group chat',
                    onPressed: onChatTap,
                    style: IconButton.styleFrom(
                      backgroundColor: accent.withValues(alpha: 0.14),
                      foregroundColor: accent,
                    ),
                    icon: const Icon(Icons.forum_outlined, size: 19),
                  ),
                  const SizedBox(width: 6),
                ],
                OutlinedButton.icon(
                  onPressed: onToggleMembership,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: accent,
                    side: BorderSide(color: accent.withValues(alpha: 0.6)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Joined'),
                ),
              ] else
                FilledButton.icon(
                  onPressed: circle.isFull ? null : onToggleMembership,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  icon: Icon(
                    circle.isFull
                        ? Icons.lock_outline_rounded
                        : Icons.group_add_rounded,
                    size: 18,
                  ),
                  label: Text(circle.isFull ? 'Full' : 'Join'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.label,
    required this.color,
    required this.isDark,
  });

  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isDark ? Colors.white : color,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
      ),
    );
  }
}
