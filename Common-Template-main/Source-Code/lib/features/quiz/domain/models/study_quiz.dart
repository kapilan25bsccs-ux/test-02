import 'package:material_ui/material_ui.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Difficulty rating for a [StudyQuiz].
enum QuizDifficulty {
  easy('Easy', Color(0xFF059669)),
  medium('Medium', Color(0xFFD97706)),
  hard('Hard', Color(0xFFDC2626));

  const QuizDifficulty(this.label, this.color);

  final String label;
  final Color color;
}

/// A single multiple-choice question with answer options and explanation.
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String id;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
}

/// A curated interactive multiple-choice quiz linked to a [StudySubject].
class StudyQuiz {
  const StudyQuiz({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.estimatedMinutes,
    required this.questions,
  });

  final String id;
  final String subjectId;
  final String title;
  final String description;
  final QuizDifficulty difficulty;
  final int estimatedMinutes;
  final List<QuizQuestion> questions;

  StudySubject? get subject => SubjectCatalog.findById(subjectId);

  int get questionCount => questions.length;
}

/// Saved score record for a completed quiz attempt.
class QuizAttempt {
  const QuizAttempt({
    required this.quizId,
    required this.score,
    required this.totalQuestions,
    required this.completedAt,
    this.chosenAnswers = const [],
  });

  final String quizId;
  final int score;
  final int totalQuestions;
  final DateTime completedAt;
  final List<int> chosenAnswers;

  int get incorrectCount =>
      (totalQuestions - score).clamp(0, totalQuestions);

  double get accuracy =>
      totalQuestions == 0 ? 0 : (score / totalQuestions).clamp(0.0, 1.0);

  int get percent => (accuracy * 100).round();

  Map<String, dynamic> toJson() => {
        'quizId': quizId,
        'score': score,
        'totalQuestions': totalQuestions,
        'completedAt': completedAt.toIso8601String(),
        'chosenAnswers': chosenAnswers,
      };

  factory QuizAttempt.fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['chosenAnswers'];
    return QuizAttempt(
      quizId: json['quizId'] as String,
      score: json['score'] as int,
      totalQuestions: json['totalQuestions'] as int,
      completedAt: DateTime.parse(json['completedAt'] as String),
      chosenAnswers: rawAnswers is List
          ? rawAnswers.whereType<int>().toList()
          : const [],
    );
  }
}
