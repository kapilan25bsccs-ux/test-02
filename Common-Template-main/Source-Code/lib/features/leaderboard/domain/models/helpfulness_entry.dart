import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:study_circle/features/auth/domain/models/student_user.dart';
import 'package:study_circle/features/circles/domain/models/chat_message.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';
import 'package:study_circle/features/materials/domain/models/study_material.dart';
import 'package:study_circle/features/notes/domain/models/study_note.dart';
import 'package:study_circle/features/sessions/domain/models/group_session.dart';

/// Transparent point weights awarded for helpful student contributions.
abstract final class HelpfulnessWeights {
  static const int noteShared = 20;
  static const int materialUploaded = 25;
  static const int sessionHosted = 30;
  static const int circleCreated = 15;
  static const int goalCompleted = 15;
  static const int quizCompleted = 15;
  static const int activityCompleted = 10;
  static const int chatMessage = 5;
  static const int peerHelpfulVote = 10;
}

/// Ranked student entry displayed on the Helpfulness Leaderboard.
class StudentHelpfulnessEntry {
  const StudentHelpfulnessEntry({
    required this.studentId,
    required this.fullName,
    required this.department,
    required this.yearLevel,
    required this.rank,
    required this.totalPoints,
    required this.notesCount,
    required this.materialsCount,
    required this.sessionsHostedCount,
    required this.circlesCreatedCount,
    required this.messagesCount,
    required this.helpfulVotes,
    this.bonusPoints = 0,
    required this.isCurrentUser,
    this.photoBytes,
  });

  final String studentId;
  final String fullName;
  final String department;
  final String yearLevel;
  final int rank;
  final int totalPoints;
  final int notesCount;
  final int materialsCount;
  final int sessionsHostedCount;
  final int circlesCreatedCount;
  final int messagesCount;
  final int helpfulVotes;
  final int bonusPoints;
  final bool isCurrentUser;
  final Uint8List? photoBytes;

  String get displayName => isCurrentUser ? '$fullName (You)' : fullName;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  (String, Color) get tierBadge {
    if (totalPoints >= 180) return ('Top Mentor', const Color(0xFFD97706));
    if (totalPoints >= 120) return ('Super Helper', const Color(0xFF4F46E5));
    if (totalPoints >= 60) return ('Contributor', const Color(0xFF0D9488));
    return ('Rising Star', const Color(0xFF0284C7));
  }

  String get breakdownSummary {
    final parts = <String>[];
    if (notesCount > 0) parts.add('$notesCount notes');
    if (materialsCount > 0) parts.add('$materialsCount docs');
    if (sessionsHostedCount > 0) parts.add('$sessionsHostedCount sessions');
    if (messagesCount > 0) parts.add('$messagesCount msgs');
    if (helpfulVotes > 0) parts.add('$helpfulVotes kudos');
    if (bonusPoints > 0) parts.add('+$bonusPoints bonus');
    if (parts.isEmpty) return 'Ready to help peers';
    return parts.join(' • ');
  }
}

/// Computes live student rankings from notes, materials, sessions, circles,
/// chat messages, and peer helpfulness votes.
abstract final class HelpfulnessCalculator {
  static const Map<String, ({String name, String dept, String year, int baseVotes})>
      _seededProfiles = {
    'm1': (name: 'Aarav Mehta', dept: 'Computer Science', year: '3rd Year', baseVotes: 6),
    'm2': (name: 'Neha Verma', dept: 'Mathematics', year: '2nd Year', baseVotes: 8),
    'm3': (name: 'Riya Kapoor', dept: 'Design', year: '3rd Year', baseVotes: 5),
    'm4': (name: 'Karthik Nair', dept: 'Data Science', year: 'Graduate', baseVotes: 4),
    'm5': (name: 'Divya Rao', dept: 'Computer Science', year: '3rd Year', baseVotes: 5),
    'm6': (name: 'Rohan Iyer', dept: 'Electronics & ECE', year: '1st Year', baseVotes: 2),
    'm7': (name: 'Ananya Das', dept: 'Computer Science', year: '3rd Year', baseVotes: 4),
    'm8': (name: 'Vikram Singh', dept: 'Business', year: '2nd Year', baseVotes: 2),
  };

  static List<StudentHelpfulnessEntry> buildRankings({
    required StudentUser? currentUser,
    required List<StudyNote> notes,
    required List<StudyMaterial> materials,
    required List<GroupSession> sessions,
    required List<StudyCircle> circles,
    required Map<String, List<ChatMessage>> chatThreads,
    required Map<String, int> extraKudos,
    Map<String, int> extraBonusPoints = const {},
  }) {
    final ids = <String>{
      ..._seededProfiles.keys,
      if (currentUser != null) currentUser.id,
    };

    final notesCount = <String, int>{};
    final materialsCount = <String, int>{};
    final sessionsCount = <String, int>{};
    final circlesCount = <String, int>{};
    final messagesCount = <String, int>{};

    for (final n in notes) {
      if (ids.contains(n.authorId)) {
        notesCount[n.authorId] = (notesCount[n.authorId] ?? 0) + 1;
      }
    }
    for (final m in materials) {
      if (ids.contains(m.uploadedById)) {
        materialsCount[m.uploadedById] =
            (materialsCount[m.uploadedById] ?? 0) + 1;
      }
    }
    for (final s in sessions) {
      if (ids.contains(s.createdById)) {
        sessionsCount[s.createdById] = (sessionsCount[s.createdById] ?? 0) + 1;
      }
    }
    for (final c in circles) {
      if (ids.contains(c.createdById)) {
        circlesCount[c.createdById] = (circlesCount[c.createdById] ?? 0) + 1;
      }
    }
    for (final thread in chatThreads.values) {
      for (final msg in thread) {
        if (!msg.isSystem && ids.contains(msg.senderId)) {
          messagesCount[msg.senderId] = (messagesCount[msg.senderId] ?? 0) + 1;
        }
      }
    }

    final rawEntries = <StudentHelpfulnessEntry>[];
    for (final id in ids) {
      final isSelf = currentUser != null && id == currentUser.id;
      final seeded = _seededProfiles[id];
      final nCount = notesCount[id] ?? 0;
      final mCount = materialsCount[id] ?? 0;
      final sCount = sessionsCount[id] ?? 0;
      final cCount = circlesCount[id] ?? 0;
      final msgCount = messagesCount[id] ?? 0;
      final votes = (seeded?.baseVotes ?? 0) + (extraKudos[id] ?? 0);
      final bonus = extraBonusPoints[id] ?? 0;

      final points = nCount * HelpfulnessWeights.noteShared +
          mCount * HelpfulnessWeights.materialUploaded +
          sCount * HelpfulnessWeights.sessionHosted +
          cCount * HelpfulnessWeights.circleCreated +
          msgCount * HelpfulnessWeights.chatMessage +
          votes * HelpfulnessWeights.peerHelpfulVote +
          bonus;

      rawEntries.add(
        StudentHelpfulnessEntry(
          studentId: id,
          fullName: isSelf ? currentUser.fullName : (seeded?.name ?? 'Student'),
          department: isSelf
              ? currentUser.department
              : (seeded?.dept ?? 'General'),
          yearLevel:
              isSelf ? currentUser.yearLevel : (seeded?.year ?? 'Student'),
          rank: 0,
          totalPoints: points,
          notesCount: nCount,
          materialsCount: mCount,
          sessionsHostedCount: sCount,
          circlesCreatedCount: cCount,
          messagesCount: msgCount,
          helpfulVotes: votes,
          bonusPoints: bonus,
          isCurrentUser: isSelf,
          photoBytes: isSelf ? currentUser.photoBytes : null,
        ),
      );
    }

    // Sort descending by total points, then alphabetically for stable tie order.
    rawEntries.sort((a, b) {
      final cmp = b.totalPoints.compareTo(a.totalPoints);
      if (cmp != 0) return cmp;
      return a.fullName.compareTo(b.fullName);
    });

    // Assign standard competition ranks (ties share rank).
    final ranked = <StudentHelpfulnessEntry>[];
    for (var i = 0; i < rawEntries.length; i++) {
      final e = rawEntries[i];
      final rank = (i > 0 && e.totalPoints == rawEntries[i - 1].totalPoints)
          ? ranked[i - 1].rank
          : i + 1;
      ranked.add(
        StudentHelpfulnessEntry(
          studentId: e.studentId,
          fullName: e.fullName,
          department: e.department,
          yearLevel: e.yearLevel,
          rank: rank,
          totalPoints: e.totalPoints,
          notesCount: e.notesCount,
          materialsCount: e.materialsCount,
          sessionsHostedCount: e.sessionsHostedCount,
          circlesCreatedCount: e.circlesCreatedCount,
          messagesCount: e.messagesCount,
          helpfulVotes: e.helpfulVotes,
          bonusPoints: e.bonusPoints,
          isCurrentUser: e.isCurrentUser,
          photoBytes: e.photoBytes,
        ),
      );
    }
    return ranked;
  }
}
