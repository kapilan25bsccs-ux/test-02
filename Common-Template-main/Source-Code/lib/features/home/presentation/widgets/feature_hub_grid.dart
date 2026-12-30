import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/app/theme/app_colors.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/section_card.dart';

class _FeatureDestination {
  const _FeatureDestination({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.route,
    this.isBranch = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final String route;
  final bool isBranch;
}

/// Responsive navigation hub linking to all primary StudyCircle features.
class FeatureHubGrid extends StatelessWidget {
  const FeatureHubGrid({super.key});

  static const _features = <_FeatureDestination>[
    _FeatureDestination(
      title: 'Study Circles',
      subtitle: 'Join peer groups',
      icon: Icons.groups_rounded,
      accentColor: AppColors.tealAccent,
      route: AppRoutes.circles,
      isBranch: true,
    ),
    _FeatureDestination(
      title: 'Focus Timer',
      subtitle: 'Deep work sessions',
      icon: Icons.timer_rounded,
      accentColor: AppColors.seed,
      route: AppRoutes.focus,
      isBranch: true,
    ),
    _FeatureDestination(
      title: 'Study Planner',
      subtitle: 'Tasks & deadlines',
      icon: Icons.event_note_rounded,
      accentColor: AppColors.amberAccent,
      route: AppRoutes.planner,
    ),
    _FeatureDestination(
      title: 'Shared Notes',
      subtitle: 'Guides & summaries',
      icon: Icons.auto_stories_rounded,
      accentColor: Color(0xFFE11D48),
      route: AppRoutes.notes,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 680 ? 4 : 2;
        const spacing = AppConstants.spacingMd;
        final itemWidth =
            (constraints.maxWidth - (spacing * (crossAxisCount - 1))) /
                crossAxisCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final feature in _features)
              SizedBox(
                width: itemWidth,
                child: _FeatureTile(feature: feature),
              ),
          ],
        );
      },
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.feature});

  final _FeatureDestination feature;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return SectionCard(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      onTap: () {
        if (feature.isBranch) {
          context.go(feature.route);
        } else {
          context.push(feature.route);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: feature.accentColor.withValues(
                    alpha: isDark ? 0.22 : 0.12,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Icon(
                  feature.icon,
                  color: feature.accentColor,
                  size: 22,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Text(
            feature.title,
            style: theme.textTheme.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            feature.subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
