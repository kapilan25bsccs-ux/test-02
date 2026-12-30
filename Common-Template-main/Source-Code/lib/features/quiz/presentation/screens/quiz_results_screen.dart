import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/quiz/data/quiz_repository.dart';
import 'package:study_circle/features/quiz/domain/models/study_quiz.dart';
import 'package:study_circle/features/quiz/presentation/providers/quiz_provider.dart';

enum _AnswerFilter { all, correct, incorrect }

/// Standalone screen showing submitted quiz scores, stats, and full answer review.
///
/// Can be pushed directly via `/quizzes/:quizId/results` (loads the latest saved
/// attempt) or rendered immediately after submission from `QuizPlayScreen`.
class QuizResultsScreen extends ConsumerStatefulWidget {
  const QuizResultsScreen({
    super.key,
    required this.quizId,
    this.attempt,
    this.isNewBest = false,
    this.onRetake,
    this.onBackToHub,
  });

  final String quizId;
  final QuizAttempt? attempt;
  final bool isNewBest;
  final VoidCallback? onRetake;
  final VoidCallback? onBackToHub;

  @override
  ConsumerState<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends ConsumerState<QuizResultsScreen> {
  static const _optionLetters = ['A', 'B', 'C', 'D'];
  static const Color _correctColor = Color(0xFF059669);
  static const Color _wrongColor = Color(0xFFDC2626);

  _AnswerFilter _filter = _AnswerFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final quiz = ref.watch(quizRepositoryProvider).findById(widget.quizId);
    final attempts = ref.watch(quizAttemptsProvider);
    final notifier = ref.read(quizAttemptsProvider.notifier);

    if (quiz == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz Results')),
        body: const EmptyStateView(
          icon: Icons.quiz_outlined,
          title: 'Quiz Not Found',
          message: 'This quiz could not be loaded.',
        ),
      );
    }

    final attempt = widget.attempt ?? notifier.latestAttemptFor(quiz.id);
    if (attempt == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz Results')),
        body: EmptyStateView(
          icon: Icons.assignment_outlined,
          title: 'No Results Yet',
          message: 'Complete and submit this quiz to view your score and answers.',
          action: FilledButton.icon(
            onPressed: () => context.go(AppRoutes.quizPlayPath(quiz.id)),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Start Quiz'),
          ),
        ),
      );
    }

    final bestAttempt = notifier.bestAttemptFor(quiz.id);
    final quizAttemptCount = attempts.where((a) => a.quizId == quiz.id).length;
    final subject = quiz.subject;
    final accent = subject?.accentColor ?? colorScheme.primary;
    final total = quiz.questions.length;
    final score = attempt.score;
    final incorrect = (total - score).clamp(0, total);
    final ratio = total == 0 ? 0.0 : (score / total).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();

    final (headline, subtitle) = switch (percent) {
      >= 90 => (
          'Outstanding work!',
          'You mastered nearly every question in this quiz.',
        ),
      >= 70 => (
          'Great job!',
          'Strong understanding — review the missed items below.',
        ),
      >= 50 => (
          'Solid progress!',
          'Good foundation. Check the correct answers to level up.',
        ),
      _ => (
          'Keep practicing!',
          'Use the answer breakdown below to reinforce key concepts.',
        ),
    };

    final reviewIndices = <int>[];
    for (var i = 0; i < quiz.questions.length; i++) {
      final chosen =
          i < attempt.chosenAnswers.length ? attempt.chosenAnswers[i] : -1;
      final isRight = chosen == quiz.questions[i].correctIndex;
      if (_filter == _AnswerFilter.all ||
          (_filter == _AnswerFilter.correct && isRight) ||
          (_filter == _AnswerFilter.incorrect && !isRight)) {
        reviewIndices.add(i);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Results'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              AppConstants.spacingXl,
            ),
            children: [
              // Animated circular score hero card.
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accent, accent.withValues(alpha: 0.76)],
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                ),
                child: Column(
                  children: [
                    if (widget.isNewBest)
                      Container(
                        margin: const EdgeInsets.only(
                          bottom: AppConstants.spacingSm,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCD34D).withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFFFCD34D),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.emoji_events_rounded,
                              color: Color(0xFFFCD34D),
                              size: 16,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'New Best Score!',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Circular animated score gauge.
                    SizedBox(
                      width: 148,
                      height: 148,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: ratio),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return CustomPaint(
                            painter: _ScoreRingPainter(
                              progress: value,
                              trackColor: Colors.white.withValues(alpha: 0.22),
                              progressColor: Colors.white,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$score / $total',
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '$percent% accuracy',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.90),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    Text(
                      headline,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${quiz.title} • Attempt #$quizAttemptCount',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Wrap(
                      spacing: AppConstants.spacingSm,
                      runSpacing: AppConstants.spacingSm,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: widget.onRetake ??
                              () => context.pushReplacement(
                                    AppRoutes.quizPlayPath(quiz.id),
                                  ),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: accent,
                          ),
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Retake Quiz'),
                        ),
                        OutlinedButton.icon(
                          onPressed: widget.onBackToHub ?? () => context.pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.55),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: const Text('Back to Quizzes'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Score breakdown stat cards.
              Row(
                children: [
                  Expanded(
                    child: _ScoreMetricCard(
                      icon: Icons.check_circle_rounded,
                      label: 'Correct',
                      value: '$score',
                      color: _correctColor,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: _ScoreMetricCard(
                      icon: Icons.cancel_rounded,
                      label: 'Incorrect',
                      value: '$incorrect',
                      color: _wrongColor,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: _ScoreMetricCard(
                      icon: Icons.workspace_premium_rounded,
                      label: 'Best Score',
                      value: bestAttempt != null
                          ? '${bestAttempt.percent}%'
                          : '$percent%',
                      color: const Color(0xFFD97706),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingLg),
              // Correct Answers & Review section header + filter chips.
              Text(
                'Correct Answers & Review',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingXs,
                children: [
                  ChoiceChip(
                    label: Text('All ($total)'),
                    selected: _filter == _AnswerFilter.all,
                    onSelected: (_) =>
                        setState(() => _filter = _AnswerFilter.all),
                  ),
                  ChoiceChip(
                    avatar: const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: _correctColor,
                    ),
                    label: Text('Correct ($score)'),
                    selected: _filter == _AnswerFilter.correct,
                    onSelected: (_) =>
                        setState(() => _filter = _AnswerFilter.correct),
                  ),
                  ChoiceChip(
                    avatar: const Icon(
                      Icons.cancel_rounded,
                      size: 16,
                      color: _wrongColor,
                    ),
                    label: Text('Incorrect ($incorrect)'),
                    selected: _filter == _AnswerFilter.incorrect,
                    onSelected: (_) =>
                        setState(() => _filter = _AnswerFilter.incorrect),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingMd),
              if (reviewIndices.isEmpty)
                SectionCard(
                  padding: const EdgeInsets.all(AppConstants.spacingLg),
                  child: Center(
                    child: Text(
                      _filter == _AnswerFilter.incorrect
                          ? 'Perfect score — no incorrect answers!'
                          : 'No questions match this filter.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    for (var k = 0; k < reviewIndices.length; k++) ...[
                      if (k > 0)
                        const SizedBox(height: AppConstants.spacingMd),
                      _QuestionReviewCard(
                        number: reviewIndices[k] + 1,
                        question: quiz.questions[reviewIndices[k]],
                        chosenIndex: reviewIndices[k] <
                                attempt.chosenAnswers.length
                            ? attempt.chosenAnswers[reviewIndices[k]]
                            : -1,
                        optionLetters: _optionLetters,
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

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 9;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _ScoreMetricCard extends StatelessWidget {
  const _ScoreMetricCard({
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
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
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

class _QuestionReviewCard extends StatelessWidget {
  const _QuestionReviewCard({
    required this.number,
    required this.question,
    required this.chosenIndex,
    required this.optionLetters,
  });

  final int number;
  final QuizQuestion question;
  final int chosenIndex;
  final List<String> optionLetters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isRight = chosenIndex == question.correctIndex;
    final statusColor = isRight
        ? _QuizResultsScreenState._correctColor
        : _QuizResultsScreenState._wrongColor;

    final hasRecordedChoice =
        chosenIndex >= 0 && chosenIndex < question.options.length;

    return SectionCard(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: isDark ? 0.24 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isRight
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      size: 14,
                      color: statusColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isRight ? 'Correct' : 'Incorrect',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                'Q$number',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingSm),
          Text(
            question.prompt,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          // All answer options highlighted with correct vs chosen state.
          for (var i = 0; i < question.options.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Builder(
              builder: (context) {
                final isCorrectOpt = i == question.correctIndex;
                final isChosenWrong = !isCorrectOpt && i == chosenIndex;
                final letter =
                    i < optionLetters.length ? optionLetters[i] : '${i + 1}';

                final bg = isCorrectOpt
                    ? _QuizResultsScreenState._correctColor.withValues(
                        alpha: isDark ? 0.22 : 0.11,
                      )
                    : isChosenWrong
                        ? _QuizResultsScreenState._wrongColor.withValues(
                            alpha: isDark ? 0.22 : 0.10,
                          )
                        : colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.45,
                          );

                final border = isCorrectOpt
                    ? _QuizResultsScreenState._correctColor
                    : isChosenWrong
                        ? _QuizResultsScreenState._wrongColor
                        : Colors.transparent;

                final labelColor = isCorrectOpt
                    ? _QuizResultsScreenState._correctColor
                    : isChosenWrong
                        ? _QuizResultsScreenState._wrongColor
                        : colorScheme.onSurfaceVariant;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: border,
                      width: isCorrectOpt || isChosenWrong ? 1.4 : 0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '$letter.',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: labelColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          question.options[i],
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: isCorrectOpt || isChosenWrong
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isCorrectOpt || isChosenWrong
                                ? colorScheme.onSurface
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (isCorrectOpt)
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: _QuizResultsScreenState._correctColor,
                        )
                      else if (isChosenWrong)
                        const Icon(
                          Icons.cancel_rounded,
                          size: 16,
                          color: _QuizResultsScreenState._wrongColor,
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: AppConstants.spacingSm),
          if (!isRight && hasRecordedChoice)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                'Your answer: ${question.options[chosenIndex]}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: _QuizResultsScreenState._wrongColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Text(
            'Correct answer: ${question.options[question.correctIndex]}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: _QuizResultsScreenState._correctColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 16,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    question.explanation,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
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
