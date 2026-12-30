import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/quiz/data/quiz_repository.dart';
import 'package:study_circle/features/quiz/domain/models/study_quiz.dart';
import 'package:study_circle/features/quiz/presentation/providers/quiz_provider.dart';

/// Interactive multiple-choice quiz player with instant feedback and results review.
class QuizPlayScreen extends ConsumerStatefulWidget {
  const QuizPlayScreen({
    super.key,
    required this.quizId,
  });

  final String quizId;

  @override
  ConsumerState<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends ConsumerState<QuizPlayScreen> {
  static const _optionLetters = ['A', 'B', 'C', 'D'];
  static const Color _correctColor = Color(0xFF059669);
  static const Color _wrongColor = Color(0xFFDC2626);

  final _scrollController = ScrollController();
  int _currentIndex = 0;
  int _score = 0;
  int? _selectedOption;
  bool _isFinished = false;
  final List<int> _chosenAnswers = [];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _resetScroll() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _selectOption(QuizQuestion question, int optionIndex) {
    if (_selectedOption != null) return;
    setState(() {
      _selectedOption = optionIndex;
      _chosenAnswers.add(optionIndex);
      if (optionIndex == question.correctIndex) {
        _score++;
      }
    });
  }

  Future<void> _advance(StudyQuiz quiz) async {
    if (_currentIndex + 1 < quiz.questions.length) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
      });
      _resetScroll();
      return;
    }

    await ref.read(quizAttemptsProvider.notifier).recordAttempt(
          quizId: quiz.id,
          score: _score,
          totalQuestions: quiz.questions.length,
        );
    if (mounted) {
      setState(() => _isFinished = true);
    }
  }

  void _retake() {
    setState(() {
      _currentIndex = 0;
      _score = 0;
      _selectedOption = null;
      _isFinished = false;
      _chosenAnswers.clear();
    });
    _resetScroll();
  }

  @override
  Widget build(BuildContext context) {
    final quiz = ref.watch(quizRepositoryProvider).findById(widget.quizId);

    if (quiz == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const EmptyStateView(
          icon: Icons.quiz_outlined,
          title: 'Quiz Not Found',
          message: 'This quiz could not be loaded.',
        ),
      );
    }

    final subject = quiz.subject;
    final accent = subject?.accentColor ?? Theme.of(context).colorScheme.primary;

    if (_isFinished) {
      return _QuizResultsView(
        quiz: quiz,
        score: _score,
        chosenAnswers: _chosenAnswers,
        accentColor: accent,
        onRetake: _retake,
        onBackToHub: () => context.pop(),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final question = quiz.questions[_currentIndex];
    final hasAnswered = _selectedOption != null;
    final progress = (_currentIndex + (hasAnswered ? 1 : 0)) /
        quiz.questions.length;
    final isLastQuestion = _currentIndex + 1 == quiz.questions.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          quiz.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingMd),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Score: $_score',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Linear progress bar.
          LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    AppConstants.spacingMd,
                    AppConstants.spacingMd,
                    AppConstants.spacingXl,
                  ),
                  children: [
                    // Question counter header.
                    Row(
                      children: [
                        Text(
                          'Question ${_currentIndex + 1} of ${quiz.questions.length}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          quiz.difficulty.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: quiz.difficulty.color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    // Question prompt card.
                    SectionCard(
                      padding: const EdgeInsets.all(AppConstants.spacingLg),
                      child: Text(
                        question.prompt,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Multiple-choice answer options.
                    for (var i = 0; i < question.options.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingSm),
                      _OptionTile(
                        letter: i < _optionLetters.length
                            ? _optionLetters[i]
                            : '${i + 1}',
                        text: question.options[i],
                        accentColor: accent,
                        state: _resolveOptionState(
                          index: i,
                          correctIndex: question.correctIndex,
                          selectedIndex: _selectedOption,
                        ),
                        onTap: hasAnswered
                            ? null
                            : () => _selectOption(question, i),
                      ),
                    ],
                    // Instant explanation banner after answering.
                    if (hasAnswered) ...[
                      const SizedBox(height: AppConstants.spacingMd),
                      _ExplanationCard(
                        isCorrect: _selectedOption == question.correctIndex,
                        explanation: question.explanation,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          // Sticky bottom Next / Finish button.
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
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: hasAnswered ? () => _advance(quiz) : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: Icon(
                          isLastQuestion
                              ? Icons.emoji_events_rounded
                              : Icons.arrow_forward_rounded,
                        ),
                        label: Text(
                          isLastQuestion ? 'View Results' : 'Next Question',
                        ),
                      ),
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

  _OptionState _resolveOptionState({
    required int index,
    required int correctIndex,
    required int? selectedIndex,
  }) {
    if (selectedIndex == null) return _OptionState.idle;
    if (index == correctIndex) return _OptionState.correct;
    if (index == selectedIndex) return _OptionState.wrong;
    return _OptionState.dimmed;
  }
}

enum _OptionState { idle, correct, wrong, dimmed }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.accentColor,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final String text;
  final Color accentColor;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final (bgColor, borderColor, badgeColor, trailingIcon) = switch (state) {
      _OptionState.correct => (
          _QuizPlayScreenState._correctColor.withValues(
            alpha: isDark ? 0.22 : 0.11,
          ),
          _QuizPlayScreenState._correctColor,
          _QuizPlayScreenState._correctColor,
          Icons.check_circle_rounded,
        ),
      _OptionState.wrong => (
          _QuizPlayScreenState._wrongColor.withValues(
            alpha: isDark ? 0.22 : 0.11,
          ),
          _QuizPlayScreenState._wrongColor,
          _QuizPlayScreenState._wrongColor,
          Icons.cancel_rounded,
        ),
      _OptionState.dimmed => (
          colorScheme.surface,
          colorScheme.outlineVariant.withValues(alpha: 0.6),
          colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          null,
        ),
      _OptionState.idle => (
          isDark ? colorScheme.surfaceContainerLow : colorScheme.surface,
          colorScheme.outlineVariant,
          accentColor,
          null,
        ),
    };

    return Opacity(
      opacity: state == _OptionState.dimmed ? 0.65 : 1.0,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingMd,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(
                color: borderColor,
                width: state == _OptionState.correct ||
                        state == _OptionState.wrong
                    ? 2
                    : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: badgeColor.withValues(
                      alpha: state == _OptionState.idle ? 0.14 : 1.0,
                    ),
                  ),
                  child: Text(
                    letter,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: state == _OptionState.idle
                          ? badgeColor
                          : Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.spacingMd),
                Expanded(
                  child: Text(
                    text,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: AppConstants.spacingSm),
                  Icon(trailingIcon, color: badgeColor, size: 22),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExplanationCard extends StatelessWidget {
  const _ExplanationCard({
    required this.isCorrect,
    required this.explanation,
  });

  final bool isCorrect;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tone = isCorrect
        ? _QuizPlayScreenState._correctColor
        : _QuizPlayScreenState._wrongColor;

    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: isDark ? 0.20 : 0.09),
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: tone.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isCorrect ? Icons.check_circle_rounded : Icons.lightbulb_rounded,
            color: tone,
            size: 22,
          ),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCorrect ? 'Correct!' : 'Not quite — here is why:',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: tone,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  explanation,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizResultsView extends StatelessWidget {
  const _QuizResultsView({
    required this.quiz,
    required this.score,
    required this.chosenAnswers,
    required this.accentColor,
    required this.onRetake,
    required this.onBackToHub,
  });

  final StudyQuiz quiz;
  final int score;
  final List<int> chosenAnswers;
  final Color accentColor;
  final VoidCallback onRetake;
  final VoidCallback onBackToHub;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final total = quiz.questions.length;
    final ratio = total == 0 ? 0.0 : score / total;
    final percent = (ratio * 100).round();

    final headline = switch (percent) {
      >= 90 => 'Outstanding work!',
      >= 70 => 'Great job!',
      >= 50 => 'Solid progress!',
      _ => 'Keep practicing!',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Results'),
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
              // Score hero card.
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accentColor, accentColor.withValues(alpha: 0.78)],
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      color: Color(0xFFFCD34D),
                      size: 44,
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      headline,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      quiz.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Text(
                      '$score / $total',
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$percent% accuracy',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.90),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Wrap(
                      spacing: AppConstants.spacingSm,
                      runSpacing: AppConstants.spacingSm,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: onRetake,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: accentColor,
                          ),
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Retake Quiz'),
                        ),
                        OutlinedButton.icon(
                          onPressed: onBackToHub,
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
              const SizedBox(height: AppConstants.spacingLg),
              Text(
                'Answer Review',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              for (var i = 0; i < quiz.questions.length; i++) ...[
                if (i > 0) const SizedBox(height: AppConstants.spacingSm),
                Builder(
                  builder: (context) {
                    final q = quiz.questions[i];
                    final chosen =
                        i < chosenAnswers.length ? chosenAnswers[i] : -1;
                    final isRight = chosen == q.correctIndex;
                    final statusColor = isRight
                        ? _QuizPlayScreenState._correctColor
                        : _QuizPlayScreenState._wrongColor;

                    return SectionCard(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                isRight
                                    ? Icons.check_circle_rounded
                                    : Icons.cancel_rounded,
                                color: statusColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${i + 1}. ${q.prompt}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (!isRight &&
                              chosen >= 0 &&
                              chosen < q.options.length)
                            Text(
                              'Your answer: ${q.options[chosen]}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: _QuizPlayScreenState._wrongColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          Text(
                            'Correct answer: ${q.options[q.correctIndex]}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: _QuizPlayScreenState._correctColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            q.explanation,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
