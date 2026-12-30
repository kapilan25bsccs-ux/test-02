import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/quiz/domain/models/study_quiz.dart';

/// Repository supplying curated subject quizzes and persisting attempt history.
class QuizRepository {
  QuizRepository(this._storage);

  final LocalStorageService _storage;

  List<StudyQuiz> getQuizzes() => _catalog;

  StudyQuiz? findById(String id) {
    for (final quiz in _catalog) {
      if (quiz.id == id) return quiz;
    }
    return null;
  }

  List<QuizAttempt> loadAttempts() {
    final raw = _storage.getString(AppConstants.quizAttemptsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(QuizAttempt.fromJson)
          .toList()
        ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    } on FormatException {
      return [];
    }
  }

  Future<List<QuizAttempt>> recordAttempt({
    required String quizId,
    required int score,
    required int totalQuestions,
    List<int> chosenAnswers = const [],
  }) async {
    final attempts = loadAttempts();
    final attempt = QuizAttempt(
      quizId: quizId,
      score: score,
      totalQuestions: totalQuestions,
      completedAt: DateTime.now(),
      chosenAnswers: List<int>.unmodifiable(chosenAnswers),
    );
    final updated = [attempt, ...attempts];
    final encoded = jsonEncode(updated.map((a) => a.toJson()).toList());
    await _storage.setString(AppConstants.quizAttemptsKey, encoded);
    return updated;
  }

  static const List<StudyQuiz> _catalog = <StudyQuiz>[
    StudyQuiz(
      id: 'quiz_algo_graphs',
      subjectId: 'algorithms',
      title: 'Graphs & Complexity Essentials',
      description:
          'Test your grasp of BFS, DFS, Dijkstra, and Big-O time complexity.',
      difficulty: QuizDifficulty.medium,
      estimatedMinutes: 5,
      questions: [
        QuizQuestion(
          id: 'aq1',
          prompt:
              'Which data structure powers Breadth-First Search (BFS) traversal?',
          options: [
            'Stack (LIFO)',
            'Queue (FIFO)',
            'Priority Queue',
            'Disjoint Set Union',
          ],
          correctIndex: 1,
          explanation:
              'BFS explores vertices level by level, so it uses a FIFO queue to process discovered neighbors in order.',
        ),
        QuizQuestion(
          id: 'aq2',
          prompt:
              'What is the time complexity of binary search on a sorted array of size n?',
          options: ['O(1)', 'O(log n)', 'O(n)', 'O(n log n)'],
          correctIndex: 1,
          explanation:
              'Binary search halves the remaining search interval on every comparison, yielding O(log n) time.',
        ),
        QuizQuestion(
          id: 'aq3',
          prompt:
              'When can Dijkstra’s shortest-path algorithm produce an incorrect result?',
          options: [
            'When the graph is disconnected',
            'When the graph contains a cycle',
            'When the graph has negative edge weights',
            'When the graph is directed',
          ],
          correctIndex: 2,
          explanation:
              'Dijkstra assumes adding more edges never decreases a path distance; negative weights violate this greedy invariant.',
        ),
        QuizQuestion(
          id: 'aq4',
          prompt:
              'Which sorting algorithm guarantees O(n log n) worst-case time complexity?',
          options: [
            'Bubble Sort',
            'Insertion Sort',
            'Merge Sort',
            'Quick Sort (last-element pivot)',
          ],
          correctIndex: 2,
          explanation:
              'Merge Sort always splits the array in half and merges in linear time, guaranteeing O(n log n) in all cases.',
        ),
        QuizQuestion(
          id: 'aq5',
          prompt:
              'What is the average-case lookup time complexity in a well-sized hash table?',
          options: ['O(1)', 'O(log n)', 'O(n)', 'O(n²)'],
          correctIndex: 0,
          explanation:
              'With a good hash function and low load factor, hash table lookups take constant O(1) time on average.',
        ),
      ],
    ),
    StudyQuiz(
      id: 'quiz_math_linalg',
      subjectId: 'mathematics',
      title: 'Linear Algebra Check-Up',
      description:
          'Practice determinants, eigenvalues, rank, and vector orthogonality.',
      difficulty: QuizDifficulty.easy,
      estimatedMinutes: 4,
      questions: [
        QuizQuestion(
          id: 'mq1',
          prompt: 'When is a square matrix A invertible?',
          options: [
            'When det(A) = 0',
            'When det(A) ≠ 0',
            'When all entries are positive',
            'When A is symmetric',
          ],
          correctIndex: 1,
          explanation:
              'A square matrix has an inverse if and only if its determinant is non-zero (full rank).',
        ),
        QuizQuestion(
          id: 'mq2',
          prompt:
              'What is the dot product of two orthogonal non-zero vectors?',
          options: ['1', '-1', '0', 'Undefined'],
          correctIndex: 2,
          explanation:
              'Orthogonal vectors meet at a 90° angle, and cos(90°) = 0, so their dot product is always 0.',
        ),
        QuizQuestion(
          id: 'mq3',
          prompt:
              'Which equation defines eigenvalues λ of a square matrix A?',
          options: [
            'det(A + λI) = 0',
            'det(A − λI) = 0',
            'trace(A − λI) = 1',
            'AᵀA = λI',
          ],
          correctIndex: 1,
          explanation:
              'Since Av = λv implies (A − λI)v = 0 has a non-trivial solution v, det(A − λI) must equal 0.',
        ),
        QuizQuestion(
          id: 'mq4',
          prompt:
              'What is the rank of a 3×3 identity matrix I₃?',
          options: ['0', '1', '2', '3'],
          correctIndex: 3,
          explanation:
              'All three rows/columns of I₃ are linearly independent, so its rank is 3.',
        ),
      ],
    ),
    StudyQuiz(
      id: 'quiz_aiml_basics',
      subjectId: 'ai_ml',
      title: 'AI & Machine Learning Foundations',
      description:
          'Review overfitting, activation functions, loss metrics, and validation.',
      difficulty: QuizDifficulty.medium,
      estimatedMinutes: 5,
      questions: [
        QuizQuestion(
          id: 'ai1',
          prompt:
              'Which issue occurs when a model memorizes training data and performs poorly on unseen data?',
          options: ['Underfitting', 'Overfitting', 'Normalization', 'Tokenization'],
          correctIndex: 1,
          explanation:
              'Overfitting happens when a model captures noise specific to the training set, hurting generalization.',
        ),
        QuizQuestion(
          id: 'ai2',
          prompt:
              'What is the output of the ReLU activation function for input x = −3?',
          options: ['−3', '0', '1', '3'],
          correctIndex: 1,
          explanation:
              'ReLU(x) = max(0, x), so any negative input maps to 0.',
        ),
        QuizQuestion(
          id: 'ai3',
          prompt:
              'Which metric is best suited for evaluating a severely imbalanced binary classifier?',
          options: [
            'Raw accuracy alone',
            'F1-score / Precision-Recall AUC',
            'Training loss',
            'Number of parameters',
          ],
          correctIndex: 1,
          explanation:
              'Accuracy can look high by predicting the majority class; F1 and PR-AUC capture minority-class performance.',
        ),
        QuizQuestion(
          id: 'ai4',
          prompt:
              'In transformers, self-attention weighs tokens using which three projections?',
          options: [
            'Input, Hidden, Output',
            'Query, Key, Value',
            'Mean, Variance, Bias',
            'Encoder, Decoder, Softmax',
          ],
          correctIndex: 1,
          explanation:
              'Scaled dot-product attention compares Queries against Keys to compute weights applied to Values.',
        ),
      ],
    ),
    StudyQuiz(
      id: 'quiz_mobile_flutter',
      subjectId: 'mobile_dev',
      title: 'Flutter & Dart Quickfire',
      description:
          'Brush up on widget lifecycles, const widgets, and state management.',
      difficulty: QuizDifficulty.easy,
      estimatedMinutes: 4,
      questions: [
        QuizQuestion(
          id: 'fq1',
          prompt:
              'Which widget should you use when the UI does not hold mutable internal state?',
          options: [
            'StatefulWidget',
            'StatelessWidget',
            'AnimationController',
            'ScrollController',
          ],
          correctIndex: 1,
          explanation:
              'StatelessWidget is immutable and lightweight when rendering depends only on inputs and inherited themes/providers.',
        ),
        QuizQuestion(
          id: 'fq2',
          prompt:
              'Why is adding `const` to Flutter widget constructors beneficial?',
          options: [
            'It enables network caching',
            'It lets Flutter reuse widget instances and skip unnecessary rebuilds',
            'It converts Dart code to Kotlin',
            'It automatically creates unit tests',
          ],
          correctIndex: 1,
          explanation:
              'Compile-time constant widgets are canonicalized and short-circuited during tree diffing.',
        ),
        QuizQuestion(
          id: 'fq3',
          prompt:
              'In `StatefulWidget`, where should you dispose controllers and cancel timers?',
          options: ['build()', 'initState()', 'dispose()', 'createState()'],
          correctIndex: 2,
          explanation:
              'Always release controllers, listeners, and timers inside dispose() to prevent memory leaks.',
        ),
        QuizQuestion(
          id: 'fq4',
          prompt:
              'Which keyword lets a Dart function pause until a `Future` completes?',
          options: ['yield', 'await', 'defer', 'sync'],
          correctIndex: 1,
          explanation:
              'Inside an async function, await suspends execution until the Future resolves without blocking the isolate.',
        ),
      ],
    ),
    StudyQuiz(
      id: 'quiz_uiux_principles',
      subjectId: 'ui_ux',
      title: 'UI/UX & Accessibility Principles',
      description:
          'Check your instincts on contrast ratios, tap targets, and visual hierarchy.',
      difficulty: QuizDifficulty.easy,
      estimatedMinutes: 3,
      questions: [
        QuizQuestion(
          id: 'ux1',
          prompt:
              'What is the recommended minimum touch target size for mobile buttons?',
          options: ['24×24 dp', '32×32 dp', '48×48 dp', '72×72 dp'],
          correctIndex: 2,
          explanation:
              'Material Design and accessibility guidelines recommend at least 48×48 dp for reliable tapping.',
        ),
        QuizQuestion(
          id: 'ux2',
          prompt:
              'Under WCAG AA, what minimum contrast ratio is required for normal body text?',
          options: ['2.0:1', '3.0:1', '4.5:1', '7.0:1'],
          correctIndex: 2,
          explanation:
              'WCAG AA specifies 4.5:1 for normal text and 3.0:1 for large text (18pt+ or 14pt+ bold).',
        ),
        QuizQuestion(
          id: 'ux3',
          prompt:
              'Why should error states never rely solely on red text?',
          options: [
            'Red renders slowly on OLED screens',
            'Color-blind users may miss color-only cues',
            'Red is reserved for links',
            'It breaks dark mode automatically',
          ],
          correctIndex: 1,
          explanation:
              'Pairing color with an icon and clear text ensures everyone can perceive validation feedback.',
        ),
      ],
    ),
    StudyQuiz(
      id: 'quiz_physics_optics',
      subjectId: 'physics',
      title: 'Mechanics & Wave Optics Challenge',
      description:
          'Harder concept questions on diffraction, lenses, and conservation laws.',
      difficulty: QuizDifficulty.hard,
      estimatedMinutes: 6,
      questions: [
        QuizQuestion(
          id: 'pq1',
          prompt:
              'In Young’s double-slit experiment, doubling the slit separation d does what to fringe width β?',
          options: [
            'Doubles β',
            'Halves β',
            'Quadruples β',
            'Leaves β unchanged',
          ],
          correctIndex: 1,
          explanation:
              'Fringe width β = λD / d is inversely proportional to slit separation d, so doubling d halves β.',
        ),
        QuizQuestion(
          id: 'pq2',
          prompt:
              'Which quantity is always conserved in an isolated system during an inelastic collision?',
          options: [
            'Kinetic energy',
            'Linear momentum',
            'Potential energy',
            'Speed of each body',
          ],
          correctIndex: 1,
          explanation:
              'With zero net external force, linear momentum is conserved even when kinetic energy transforms into heat/sound.',
        ),
        QuizQuestion(
          id: 'pq3',
          prompt:
              'A convex lens forms a real, inverted image of the same size when the object is placed at:',
          options: ['f', '2f', 'Between f and 2f', 'Beyond 2f'],
          correctIndex: 1,
          explanation:
              'From 1/f = 1/v − 1/u, placing the object at u = −2f yields v = +2f and magnification m = −1.',
        ),
        QuizQuestion(
          id: 'pq4',
          prompt:
              'Which phenomenon proves that light waves are transverse rather than longitudinal?',
          options: [
            'Reflection',
            'Refraction',
            'Polarization',
            'Diffraction',
          ],
          correctIndex: 2,
          explanation:
              'Only transverse waves can be polarized along a preferred plane of oscillation.',
        ),
      ],
    ),
  ];
}

final quizRepositoryProvider = Provider<QuizRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return QuizRepository(storage);
});
