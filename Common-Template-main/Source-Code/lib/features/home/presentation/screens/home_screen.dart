import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/section_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        children: [
          SectionCard(
            padding: const EdgeInsets.all(AppConstants.spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome to ${AppConstants.appName}',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppConstants.spacingSm),
                Text(
                  AppConstants.appTagline,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingLg),
                Wrap(
                  spacing: AppConstants.spacingSm,
                  runSpacing: AppConstants.spacingSm,
                  children: [
                    FilledButton.icon(
                      onPressed: () => context.go(AppRoutes.circles),
                      icon: const Icon(Icons.groups_rounded),
                      label: const Text('Browse Circles'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go(AppRoutes.focus),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start Focus'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          const Row(
            children: [
              Expanded(
                child: _QuickStatCard(
                  icon: Icons.groups_outlined,
                  label: 'Active Circles',
                  value: '0',
                ),
              ),
              SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: _QuickStatCard(
                  icon: Icons.timer_outlined,
                  label: 'Focus Minutes',
                  value: '0',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMd),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Project Ready',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppConstants.spacingSm),
                Text(
                  'Riverpod state management, GoRouter navigation, '
                  'SharedPreferences storage, Google Fonts, and Material 3 '
                  'theming are configured and ready for feature development.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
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

class _QuickStatCard extends StatelessWidget {
  const _QuickStatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colorScheme.primary),
          const SizedBox(height: AppConstants.spacingSm),
          Text(value, style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppConstants.spacingXs),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
