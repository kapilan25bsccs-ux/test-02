import 'package:material_ui/material_ui.dart';

/// Categories of group contributions and helpful activities that award points.
enum PointAwardReason {
  sessionHosted(
    'Hosted Session',
    30,
    Icons.event_available_rounded,
    Color(0xFFE11D48),
  ),
  materialUploaded(
    'Uploaded Material',
    25,
    Icons.folder_copy_rounded,
    Color(0xFF0D9488),
  ),
  noteShared(
    'Shared Note',
    20,
    Icons.auto_stories_rounded,
    Color(0xFF4F46E5),
  ),
  circleCreated(
    'Created Circle',
    15,
    Icons.groups_rounded,
    Color(0xFF0284C7),
  ),
  goalCompleted(
    'Goal Completed',
    15,
    Icons.flag_rounded,
    Color(0xFF059669),
  ),
  quizCompleted(
    'Quiz Completed',
    15,
    Icons.quiz_rounded,
    Color(0xFF7C3AED),
  ),
  peerHelpfulVote(
    'Helpful Kudos',
    10,
    Icons.thumb_up_alt_rounded,
    Color(0xFFD97706),
  ),
  activityCompleted(
    'Study Activity',
    10,
    Icons.task_alt_rounded,
    Color(0xFF0891B2),
  ),
  chatMessage(
    'Group Discussion',
    5,
    Icons.forum_rounded,
    Color(0xFF6366F1),
  );

  const PointAwardReason(this.label, this.defaultPoints, this.icon, this.color);

  final String label;
  final int defaultPoints;
  final IconData icon;
  final Color color;

  /// Whether this reason is added directly as bonus points on top of
  /// item-derived counts (`notes`, `materials`, `sessions`, `circles`, `chat`, `kudos`).
  bool get isBonusLedgerReason =>
      this == goalCompleted ||
      this == quizCompleted ||
      this == activityCompleted;

  static PointAwardReason fromName(String? value) {
    for (final reason in PointAwardReason.values) {
      if (reason.name == value) return reason;
    }
    return PointAwardReason.peerHelpfulVote;
  }
}

/// Immutable record of points awarded to a student for a contribution or helpful action.
class PointAward {
  const PointAward({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.reason,
    required this.points,
    required this.description,
    required this.awardedAt,
  });

  final String id;
  final String studentId;
  final String studentName;
  final PointAwardReason reason;
  final int points;
  final String description;
  final DateTime awardedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'studentId': studentId,
        'studentName': studentName,
        'reason': reason.name,
        'points': points,
        'description': description,
        'awardedAt': awardedAt.toIso8601String(),
      };

  factory PointAward.fromJson(Map<String, dynamic> json) {
    return PointAward(
      id: json['id'] as String,
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      reason: PointAwardReason.fromName(json['reason'] as String?),
      points: (json['points'] as int?) ?? 0,
      description: (json['description'] as String?) ?? '',
      awardedAt: DateTime.parse(json['awardedAt'] as String),
    );
  }
}

/// Shows a crisp snackbar confirming awarded contribution/helpfulness points.
void showPointsAwardedSnackBar(
  BuildContext context, {
  required int points,
  required String message,
}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFFFCD34D),
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '+$points pts • $message',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
}
