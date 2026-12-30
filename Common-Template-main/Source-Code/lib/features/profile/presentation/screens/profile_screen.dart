import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/app/theme/app_colors.dart';
import 'package:study_circle/app/theme/theme_mode_provider.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/profile/presentation/widgets/photo_picker_sheet.dart';
import 'package:study_circle/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';
import 'package:study_circle/features/subjects/presentation/widgets/subject_card.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _changePhoto(
    BuildContext context,
    WidgetRef ref, {
    required bool hasPhoto,
  }) async {
    final selection = await showProfilePhotoPicker(
      context,
      hasExistingPhoto: hasPhoto,
    );
    if (selection == null || !context.mounted) return;

    final success = await ref
        .read(authProvider.notifier)
        .updatePhoto(selection.removed ? null : selection.photoBase64);

    if (success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            selection.removed
                ? 'Profile photo removed'
                : 'Profile photo updated',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final themeMode = ref.watch(themeModeProvider);
    final user = ref.watch(authProvider).currentUser;
    final selectedSubjects =
        SubjectCatalog.resolveIds(user?.selectedSubjects ?? const []);

    final headerGradient = isDark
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
        title: const Text('Student Profile'),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: AppConstants.spacingSm),
              child: IconButton(
                tooltip: 'Edit Profile',
                onPressed: () => context.push(AppRoutes.editProfile),
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
        ],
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
              if (user != null) ...[
                // Profile hero card with avatar & photo picker badge.
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.spacingLg,
                          vertical: AppConstants.spacingLg,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: headerGradient,
                          ),
                        ),
                        child: Column(
                          children: [
                            ProfileAvatar(
                              initials: user.initials,
                              photoBytes: user.photoBytes,
                              radius: 46,
                              onEditTap: () => _changePhoto(
                                context,
                                ref,
                                hasPhoto: user.photoBytes != null,
                              ),
                            ),
                            const SizedBox(height: AppConstants.spacingMd),
                            Text(
                              user.fullName,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppConstants.spacingXs),
                            Text(
                              user.isTeacher
                                  ? '${user.department} • Verified Faculty'
                                  : '${user.department} • ${user.yearLevel}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (user.isTeacher && user.employeeId.isNotEmpty) ...[
                              const SizedBox(height: AppConstants.spacingSm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981)
                                      .withValues(alpha: 0.28),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFF6EE7B7),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.verified_user_rounded,
                                      size: 13,
                                      color: Color(0xFF6EE7B7),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Faculty ID: ${user.employeeId}',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else if (user.studentId.isNotEmpty) ...[
                              const SizedBox(height: AppConstants.spacingSm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'ID: ${user.studentId}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingMd),
                        child: Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () =>
                                    context.push(AppRoutes.editProfile),
                                icon: const Icon(Icons.edit_rounded, size: 18),
                                label: const Text('Edit Profile'),
                              ),
                            ),
                            const SizedBox(width: AppConstants.spacingSm),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _changePhoto(
                                  context,
                                  ref,
                                  hasPhoto: user.photoBytes != null,
                                ),
                                icon: const Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 18,
                                ),
                                label: const Text('Change Photo'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // Personal Details card.
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personal Details',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      _DetailRow(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: user.email,
                      ),
                      const Divider(height: 1),
                      _DetailRow(
                        icon: Icons.badge_outlined,
                        label: 'Student ID',
                        value: user.studentId.isNotEmpty
                            ? user.studentId
                            : 'Not added yet',
                        isPlaceholder: user.studentId.isEmpty,
                      ),
                      const Divider(height: 1),
                      _DetailRow(
                        icon: Icons.phone_outlined,
                        label: 'Phone',
                        value: user.phoneNumber.isNotEmpty
                            ? user.phoneNumber
                            : 'Not added yet',
                        isPlaceholder: user.phoneNumber.isEmpty,
                      ),
                      const Divider(height: 1),
                      _DetailRow(
                        icon: Icons.account_balance_outlined,
                        label: 'University / College',
                        value: user.university.isNotEmpty
                            ? user.university
                            : 'Not added yet',
                        isPlaceholder: user.university.isEmpty,
                      ),
                      const Divider(height: 1),
                      _DetailRow(
                        icon: Icons.school_outlined,
                        label: 'Department',
                        value: user.department,
                      ),
                      const Divider(height: 1),
                      _DetailRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Year of Study',
                        value: user.yearLevel,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // Bio card.
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'About & Study Goals',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () =>
                                context.push(AppRoutes.editProfile),
                            child: Text(user.bio.isEmpty ? 'Add' : 'Edit'),
                          ),
                        ],
                      ),
                      Text(
                        user.bio.isNotEmpty
                            ? user.bio
                            : 'Share a short intro about your courses, goals, '
                                'or preferred study style.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: user.bio.isNotEmpty
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant,
                          fontStyle: user.bio.isEmpty
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // Quick link to unified Learning Progress tracker.
                SectionCard(
                  onTap: () => context.push(AppRoutes.progress),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.insights_rounded,
                        color: Color(0xFF059669),
                      ),
                    ),
                    title: const Text('Learning Progress & History'),
                    subtitle: const Text(
                      'Completed goals, daily activities & quiz scores',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                SectionCard(
                  onTap: () => context.push(AppRoutes.leaderboard),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: Color(0xFFD97706),
                      ),
                    ),
                    title: const Text('Helpfulness Ranking'),
                    subtitle: const Text(
                      'Leaderboard & peer kudos points',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // Selected Subjects card.
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'My Subjects',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => context.push(AppRoutes.subjects),
                            child: Text(
                              selectedSubjects.isEmpty ? 'Select' : 'Manage',
                            ),
                          ),
                        ],
                      ),
                      if (selectedSubjects.isEmpty)
                        Text(
                          'No subjects selected yet. Tap Select to pick your courses.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      else
                        Wrap(
                          spacing: AppConstants.spacingSm,
                          runSpacing: AppConstants.spacingSm,
                          children: [
                            for (final subject in selectedSubjects)
                              SelectedSubjectChip(
                                subject: subject,
                                onTap: () => context.push(AppRoutes.subjects),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // Study Interests card.
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Study Interests',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () =>
                                context.push(AppRoutes.editProfile),
                            child: Text(
                              user.interests.isEmpty ? 'Add' : 'Edit',
                            ),
                          ),
                        ],
                      ),
                      if (user.interests.isEmpty)
                        Text(
                          'No interests selected yet.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      else
                        Wrap(
                          spacing: AppConstants.spacingSm,
                          runSpacing: AppConstants.spacingSm,
                          children: [
                            for (final topic in user.interests)
                              Chip(
                                label: Text(topic),
                                backgroundColor:
                                    colorScheme.primaryContainer.withValues(
                                  alpha: 0.55,
                                ),
                                side: BorderSide.none,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
              ],
              // Appearance card.
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Appearance',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      'Choose how ${AppConstants.appName} looks on this device. '
                      'Saved automatically offline.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_rounded),
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_rounded),
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_rounded),
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {themeMode},
                        onSelectionChanged: (selection) {
                          ref
                              .read(themeModeProvider.notifier)
                              .setThemeMode(selection.first);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              const SectionCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text(AppConstants.appName),
                  subtitle: Text('Version ${AppConstants.appVersion}'),
                ),
              ),
              if (user != null) ...[
                const SizedBox(height: AppConstants.spacingMd),
                OutlinedButton.icon(
                  onPressed: () async {
                    await ref.read(authProvider.notifier).logout();
                    if (context.mounted) {
                      context.go(AppRoutes.login);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(
                      color: colorScheme.error.withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sign Out'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isPlaceholder = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isPlaceholder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colorScheme.primary),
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
                    fontWeight:
                        isPlaceholder ? FontWeight.w400 : FontWeight.w600,
                    color: isPlaceholder
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onSurface,
                    fontStyle:
                        isPlaceholder ? FontStyle.italic : FontStyle.normal,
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
