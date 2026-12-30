import 'dart:typed_data';

import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/auth/domain/models/student_user.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';

/// Public student profile displayed inside a Study Circle's member directory.
class CircleMemberProfile {
  const CircleMemberProfile({
    required this.id,
    required this.fullName,
    required this.department,
    required this.yearLevel,
    required this.isHost,
    required this.isCurrentUser,
    this.email = '',
    this.studentId = '',
    this.university = '',
    this.bio = '',
    this.selectedSubjects = const [],
    this.interests = const [],
    this.photoBytes,
  });

  final String id;
  final String fullName;
  final String department;
  final String yearLevel;
  final bool isHost;
  final bool isCurrentUser;
  final String email;
  final String studentId;
  final String university;
  final String bio;
  final List<String> selectedSubjects;
  final List<String> interests;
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
}

/// Resolves real registered accounts and seeded demo peers into safe
/// [CircleMemberProfile] views (never exposing credentials or hashes).
abstract final class MemberProfileDirectory {
  static const Map<String, _SeededPeer> _seededPeers = {
    'm1': _SeededPeer(
      fullName: 'Aarav Mehta',
      department: 'Computer Science',
      yearLevel: '3rd Year',
      university: 'National Tech University',
      bio: 'Enjoys solving graph problems, system design, and peer code reviews.',
      selectedSubjects: ['algorithms', 'ai_ml', 'databases'],
      interests: ['Algorithms', 'AI & ML'],
    ),
    'm2': _SeededPeer(
      fullName: 'Neha Verma',
      department: 'Mathematics',
      yearLevel: '2nd Year',
      university: 'National Tech University',
      bio: 'Focused on linear algebra proofs, probability, and clean study notes.',
      selectedSubjects: ['mathematics', 'physics', 'algorithms'],
      interests: ['Mathematics', 'Data Science'],
    ),
    'm3': _SeededPeer(
      fullName: 'Riya Kapoor',
      department: 'Design',
      yearLevel: '3rd Year',
      university: 'Metro School of Design',
      bio: 'Product design student sharing Figma systems and usability critiques.',
      selectedSubjects: ['ui_ux', 'media_arts', 'web_dev'],
      interests: ['UI/UX Design', 'Web Dev'],
    ),
    'm4': _SeededPeer(
      fullName: 'Karthik Nair',
      department: 'Data Science',
      yearLevel: 'Graduate',
      university: 'National Tech University',
      bio: 'Researching applied NLP, transformer efficiency, and reproducible ML.',
      selectedSubjects: ['ai_ml', 'mathematics', 'databases'],
      interests: ['AI & ML', 'Data Science'],
    ),
    'm5': _SeededPeer(
      fullName: 'Divya Rao',
      department: 'Computer Science',
      yearLevel: '3rd Year',
      university: 'City Engineering College',
      bio: 'Building Flutter apps and helping juniors get comfortable with state management.',
      selectedSubjects: ['mobile_dev', 'web_dev', 'ui_ux'],
      interests: ['Mobile Dev', 'UI/UX Design'],
    ),
    'm6': _SeededPeer(
      fullName: 'Rohan Iyer',
      department: 'Electronics & ECE',
      yearLevel: '1st Year',
      university: 'City Engineering College',
      bio: 'Preparing for mechanics, optics, and introductory circuit labs.',
      selectedSubjects: ['physics', 'mathematics', 'chemistry'],
      interests: ['Mathematics', 'Cloud'],
    ),
    'm7': _SeededPeer(
      fullName: 'Ananya Das',
      department: 'Computer Science',
      yearLevel: '3rd Year',
      university: 'National Tech University',
      bio: 'Big fan of Pomodoro focus sprints and collaborative exam prep.',
      selectedSubjects: ['algorithms', 'cybersecurity', 'databases'],
      interests: ['Cybersecurity', 'Algorithms'],
    ),
    'm8': _SeededPeer(
      fullName: 'Vikram Singh',
      department: 'Business',
      yearLevel: '2nd Year',
      university: 'Central University',
      bio: 'Balancing quantitative economics, finance case studies, and coding basics.',
      selectedSubjects: ['economics', 'finance', 'mathematics'],
      interests: ['Data Science', 'Databases'],
    ),
  };

  static List<CircleMemberProfile> resolveMembers({
    required StudyCircle circle,
    required StudentUser? currentUser,
    required AuthRepository authRepository,
  }) {
    final profiles = <CircleMemberProfile>[];
    for (var i = 0; i < circle.memberIds.length; i++) {
      final memberId = circle.memberIds[i];
      final isHost = memberId == circle.createdById ||
          (circle.createdById.startsWith('seed_') && i == 0);
      final isCurrentUser = currentUser != null && memberId == currentUser.id;

      if (isCurrentUser) {
        profiles.add(
          CircleMemberProfile(
            id: currentUser.id,
            fullName: currentUser.fullName,
            department: currentUser.department,
            yearLevel: currentUser.yearLevel,
            isHost: isHost,
            isCurrentUser: true,
            email: currentUser.email,
            studentId: currentUser.studentId,
            university: currentUser.university,
            bio: currentUser.bio,
            selectedSubjects: currentUser.selectedSubjects,
            interests: currentUser.interests,
            photoBytes: currentUser.photoBytes,
          ),
        );
        continue;
      }

      final registered = authRepository.getUserById(memberId);
      if (registered != null) {
        profiles.add(
          CircleMemberProfile(
            id: registered.id,
            fullName: registered.fullName,
            department: registered.department,
            yearLevel: registered.yearLevel,
            isHost: isHost,
            isCurrentUser: false,
            email: registered.email,
            studentId: registered.studentId,
            university: registered.university,
            bio: registered.bio,
            selectedSubjects: registered.selectedSubjects,
            interests: registered.interests,
            photoBytes: registered.photoBytes,
          ),
        );
        continue;
      }

      final seeded = _seededPeers[memberId];
      if (seeded != null) {
        profiles.add(
          CircleMemberProfile(
            id: memberId,
            fullName: isHost ? circle.createdByName : seeded.fullName,
            department: seeded.department,
            yearLevel: seeded.yearLevel,
            isHost: isHost,
            isCurrentUser: false,
            university: seeded.university,
            bio: seeded.bio,
            selectedSubjects: seeded.selectedSubjects,
            interests: seeded.interests,
          ),
        );
        continue;
      }

      profiles.add(
        CircleMemberProfile(
          id: memberId,
          fullName: isHost ? circle.createdByName : 'Student Member',
          department: 'General Studies',
          yearLevel: circle.classLevel,
          isHost: isHost,
          isCurrentUser: false,
        ),
      );
    }
    return profiles;
  }
}

class _SeededPeer {
  const _SeededPeer({
    required this.fullName,
    required this.department,
    required this.yearLevel,
    required this.university,
    required this.bio,
    required this.selectedSubjects,
    required this.interests,
  });

  final String fullName;
  final String department;
  final String yearLevel;
  final String university;
  final String bio;
  final List<String> selectedSubjects;
  final List<String> interests;
}
