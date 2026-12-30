import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Attractive selectable card displaying a subject's icon, category, and tagline.
class SubjectCard extends StatelessWidget {
  const SubjectCard({
    super.key,
    required this.subject,
    required this.isSelected,
    required this.onTap,
  });

  final StudySubject subject;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = subject.accentColor;

    final backgroundColor = isSelected
        ? accent.withValues(alpha: isDark ? 0.22 : 0.10)
        : (isDark ? colorScheme.surfaceContainerLow : colorScheme.surface);

    final borderColor = isSelected
        ? accent
        : colorScheme.outlineVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${subject.name}, ${subject.category}',
      child: AnimatedScale(
        scale: isSelected ? 1.015 : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: Material(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(
                  color: borderColor,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tinted icon badge with gradient depth.
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isSelected
                                ? [accent, accent.withValues(alpha: 0.78)]
                                : [
                                    accent.withValues(
                                      alpha: isDark ? 0.26 : 0.16,
                                    ),
                                    accent.withValues(
                                      alpha: isDark ? 0.16 : 0.08,
                                    ),
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.30),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Icon(
                          subject.icon,
                          color: isSelected ? Colors.white : accent,
                          size: 24,
                        ),
                      ),
                      const Spacer(),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? accent
                              : colorScheme.surfaceContainerHighest,
                          border: Border.all(
                            color: isSelected
                                ? accent
                                : colorScheme.outlineVariant,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spacingMd),
                  Text(
                    subject.category.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      fontSize: 10,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subject.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subject.tagline,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact pill chip showing a selected subject with its colored icon.
class SelectedSubjectChip extends StatelessWidget {
  const SelectedSubjectChip({
    super.key,
    required this.subject,
    this.onTap,
  });

  final StudySubject subject;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = subject.accentColor;

    return Material(
      color: accent.withValues(alpha: isDark ? 0.22 : 0.11),
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(subject.icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Text(
                subject.name,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isDark ? Colors.white : accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
