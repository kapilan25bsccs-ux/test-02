import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/features/quiz/data/quiz_repository.dart';
import 'package:study_circle/features/quiz/domain/models/study_quiz.dart';

/// Exposes all available curated quizzes.
final quizzesListProvider = Provider<List<StudyQuiz>>((ref) {
  return ref.watch(quizRepositoryProvider).getQuizzes();
});

/// Tracks persisted quiz attempts and provides best-score helpers.
class QuizAttemptsNotifier extends Notifier<List<QuizAttempt>> {
  @override
  List<QuizAttempt> build() {
    return ref.watch(quizRepositoryProvider).loadAttempts();
  }

  Future<void> recordAttempt({
    required String quizId,
    required int score,
    required int totalQuestions,
    List<int> chosenAnswers = const [],
  }) async {
    final updated = await ref.read(quizRepositoryProvider).recordAttempt(
          quizId: quizId,
          score: score,
          totalQuestions: totalQuestions,
          chosenAnswers: chosenAnswers,
        );
    state = updated;
  }

  QuizAttempt? latestAttemptFor(String quizId) {
    for (final attempt in state) {
      if (attempt.quizId == quizId) return attempt;
    }
    return null;
  }

  QuizAttempt? bestAttemptFor(String quizId) {
    QuizAttempt? best;
    for (final attempt in state) {
      if (attempt.quizId != quizId) continue;
      if (best == null || attempt.accuracy > best.accuracy) {
        best = attempt;
      }
    }
    return best;
  }
}

final quizAttemptsProvider =
    NotifierProvider<QuizAttemptsNotifier, List<QuizAttempt>>(
  QuizAttemptsNotifier.new,
);
