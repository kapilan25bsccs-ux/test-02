import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/app/theme/app_colors.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/quiz/domain/models/study_quiz.dart';
import 'package:study_circle/features/quiz/presentation/providers/quiz_provider.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Hub screen showcasing interactive multiple-choice quizzes by subject & difficulty.
class QuizHubScreen extends ConsumerStatefulWidget {
  const QuizHubScreen({super.key});

  @override
  ConsumerState<QuizHubScreen> createState() => _QuizHubScreenState();
}

class _QuizHubScreenState extends ConsumerState<QuizHubScreen> {
  String? _selectedSubjectId;
  QuizDifficulty? _selectedDifficulty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final quizzes = ref.watch(quizzesListProvider);
    final attempts = ref.watch(quizAttemptsProvider);

    final completedQuizIds = attempts.map((a) => a.quizId).toSet();
    final avgAccuracy = attempts.isEmpty
        ? null
        : (attempts.fold<double>(0, (sum, a) => sum + a.accuracy) /
                attempts.length *
                100)
            .round();

    final availableSubjects = SubjectCatalog.all
        .where((s) => quizzes.any((q) => q.subjectId == s.id))
        .toList();

    final filtered = quizzes.where((quiz) {
      if (_selectedSubjectId != null && quiz.subjectId != _selectedSubjectId) {
        return false;
      }
      if (_selectedDifficulty != null &&
          quiz.difficulty != _selectedDifficulty) {
        return false;
      }
      return true;
    }).toList();

    final bannerGradient = isDark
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
        title: const Text('Interactive Quizzes'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              AppConstants.spacingXl,
            ),
            children: [
              // Hero banner.
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: bannerGradient,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.quiz_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Test Your Knowledge',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Practice multiple-choice questions with instant explanations.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.86),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Stats row.
              Row(
                children: [
                  Expanded(
                    child: _QuizStatCard(
                      icon: Icons.layers_rounded,
                      label: 'Quizzes',
                      value: '${quizzes.length}',
                      color: AppColors.seed,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: _QuizStatCard(
                      icon: Icons.check_circle_rounded,
                      label: 'Completed',
                      value: '${completedQuizIds.length}/${quizzes.length}',
                      color: AppColors.tealAccent,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: _QuizStatCard(
                      icon: Icons.trending_up_rounded,
                      label: 'Avg Score',
                      value: avgAccuracy == null ? '—' : '$avgAccuracy%',
                      color: AppColors.amberAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingLg),
              // Subject filter chips.
              Text(
                'Filter by Subject',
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
                  itemCount: availableSubjects.length + 1,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppConstants.spacingSm),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ChoiceChip(
                        label: const Text('All Subjects'),
                        selected: _selectedSubjectId == null,
                        onSelected: (_) =>
                            setState(() => _selectedSubjectId = null),
                      );
                    }
                    final subject = availableSubjects[index - 1];
                    final isSelected = _selectedSubjectId == subject.id;
                    return ChoiceChip(
                      avatar: Icon(
                        subject.icon,
                        size: 16,
                        color: isSelected
                            ? colorScheme.onSecondaryContainer
                            : subject.accentColor,
                      ),
                      label: Text(subject.name),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          _selectedSubjectId = isSelected ? null : subject.id;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              // Difficulty chips.
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingXs,
                children: [
                  ChoiceChip(
                    label: const Text('All Levels'),
                    selected: _selectedDifficulty == null,
                    onSelected: (_) =>
                        setState(() => _selectedDifficulty = null),
                  ),
                  for (final difficulty in QuizDifficulty.values)
                    ChoiceChip(
                      label: Text(difficulty.label),
                      selected: _selectedDifficulty == difficulty,
                      onSelected: (_) {
                        setState(() {
                          _selectedDifficulty =
                              _selectedDifficulty == difficulty
                                  ? null
                                  : difficulty;
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingMd),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppConstants.spacingLg),
                  child: EmptyStateView(
                    icon: Icons.quiz_outlined,
                    title: 'No Matching Quizzes',
                    message: 'Try selecting another subject or difficulty.',
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingMd),
                      _QuizCard(
                        quiz: filtered[i],
                        bestAttempt: ref
                            .read(quizAttemptsProvider.notifier)
                            .bestAttemptFor(filtered[i].id),
                        onStart: () => context.push(
                          AppRoutes.quizPlayPath(filtered[i].id),
                        ),
                        onViewResults: () => context.push(
                          AppRoutes.quizResultsPath(filtered[i].id),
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

class _QuizStatCard extends StatelessWidget {
  const _QuizStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingSm,
        vertical: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _QuizCard extends StatelessWidget {
  const _QuizCard({
    required this.quiz,
    required this.bestAttempt,
    required this.onStart,
    required this.onViewResults,
  });

  final StudyQuiz quiz;
  final QuizAttempt? bestAttempt;
  final VoidCallback onStart;
  final VoidCallback onViewResults;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final subject = quiz.subject;
    final accent = subject?.accentColor ?? colorScheme.primary;

    return SectionCard(
      onTap: onStart,
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.25 : 0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  subject?.icon ?? Icons.quiz_rounded,
                  color: accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quiz.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _QuizPill(
                          label: subject?.name ?? quiz.subjectId,
                          color: accent,
                        ),
                        _QuizPill(
                          label: quiz.difficulty.label,
                          color: quiz.difficulty.color,
                        ),
                        if (bestAttempt != null)
                          _QuizPill(
                            label: 'Best: ${bestAttempt!.percent}%',
                            color: AppColors.tealAccent,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingSm),
          Text(
            quiz.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Row(
            children: [
              Icon(
                Icons.help_outline_rounded,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                '${quiz.questionCount} questions',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Icon(
                Icons.schedule_rounded,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                '~${quiz.estimatedMinutes} min',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (bestAttempt != null) ...[
                TextButton(
                  onPressed: onViewResults,
                  child: const Text('Results'),
                ),
                const SizedBox(width: 4),
              ],
              FilledButton.icon(
                onPressed: onStart,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
                icon: Icon(
                  bestAttempt != null
                      ? Icons.replay_rounded
                      : Icons.play_arrow_rounded,
                  size: 18,
                ),
                label: Text(bestAttempt != null ? 'Retake' : 'Start'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuizPill extends StatelessWidget {
  const _QuizPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.24 : 0.12),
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
