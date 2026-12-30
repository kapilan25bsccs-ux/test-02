import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/quiz/data/quiz_repository.dart';
import 'package:study_circle/features/quiz/domain/models/study_quiz.dart';
import 'package:study_circle/features/quiz/presentation/providers/quiz_provider.dart';
import 'package:study_circle/features/quiz/presentation/screens/quiz_results_screen.dart';

/// Interactive multiple-choice quiz player with instant feedback and submission.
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
  bool _isNewBest = false;
  QuizAttempt? _submittedAttempt;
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

    final notifier = ref.read(quizAttemptsProvider.notifier);
    final previousBest = notifier.bestAttemptFor(quiz.id);
    final newAccuracy =
        quiz.questions.isEmpty ? 0.0 : _score / quiz.questions.length;
    final isNewBest =
        previousBest == null || newAccuracy > previousBest.accuracy;

    final answersSnapshot = List<int>.unmodifiable(_chosenAnswers);
    await notifier.recordAttempt(
      quizId: quiz.id,
      score: _score,
      totalQuestions: quiz.questions.length,
      chosenAnswers: answersSnapshot,
    );

    final user = ref.read(authProvider).currentUser;
    if (user != null) {
      await ref.read(pointsLedgerProvider.notifier).awardPoints(
            studentId: user.id,
            studentName: user.fullName,
            reason: PointAwardReason.quizCompleted,
            description:
                'Completed "${quiz.title}" ($_score/${quiz.questions.length})',
          );
    }

    if (mounted) {
      setState(() {
        _isNewBest = isNewBest;
        _submittedAttempt = QuizAttempt(
          quizId: quiz.id,
          score: _score,
          totalQuestions: quiz.questions.length,
          completedAt: DateTime.now(),
          chosenAnswers: answersSnapshot,
        );
        _isFinished = true;
      });
    }
  }

  void _retake() {
    setState(() {
      _currentIndex = 0;
      _score = 0;
      _selectedOption = null;
      _isFinished = false;
      _isNewBest = false;
      _submittedAttempt = null;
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

    if (_isFinished) {
      return QuizResultsScreen(
        quizId: quiz.id,
        attempt: _submittedAttempt,
        isNewBest: _isNewBest,
        onRetake: _retake,
        onBackToHub: () => context.pop(),
      );
    }

    final subject = quiz.subject;
    final accent = subject?.accentColor ?? Theme.of(context).colorScheme.primary;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final question = quiz.questions[_currentIndex];
    final hasAnswered = _selectedOption != null;
    final progress =
        (_currentIndex + (hasAnswered ? 1 : 0)) / quiz.questions.length;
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
                              ? Icons.fact_check_rounded
                              : Icons.arrow_forward_rounded,
                        ),
                        label: Text(
                          isLastQuestion ? 'Submit Quiz' : 'Next Question',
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
