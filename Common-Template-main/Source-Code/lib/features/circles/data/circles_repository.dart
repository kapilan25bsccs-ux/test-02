import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';

/// User-facing exception thrown for study circle operations.
class CircleException implements Exception {
  const CircleException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Offline-first repository storing Study Circles inside [LocalStorageService].
class CirclesRepository {
  CirclesRepository(this._storage);

  final LocalStorageService _storage;

  List<StudyCircle> loadCircles() {
    final raw = _storage.getString(AppConstants.studyCirclesKey);
    if (raw == null || raw.isEmpty) {
      return _seedCircles();
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(StudyCircle.fromJson)
          .toList();
    } on FormatException {
      return _seedCircles();
    }
  }

  Future<StudyCircle> createCircle({
    required String name,
    required String subjectId,
    required String classLevel,
    required String sectionLabel,
    required String description,
    required String meetingSchedule,
    required int maxMembers,
    required String creatorId,
    required String creatorName,
  }) async {
    final circles = loadCircles();
    final circle = StudyCircle(
      id: _generateId(),
      name: name.trim(),
      subjectId: subjectId,
      classLevel: classLevel,
      sectionLabel: sectionLabel.trim(),
      description: description.trim(),
      meetingSchedule: meetingSchedule.trim(),
      maxMembers: maxMembers,
      createdById: creatorId,
      createdByName: creatorName,
      memberIds: [creatorId],
      createdAt: DateTime.now(),
    );

    final updated = [circle, ...circles];
    await _saveCircles(updated);
    return circle;
  }

  Future<List<StudyCircle>> toggleMembership({
    required String circleId,
    required String userId,
  }) async {
    final circles = loadCircles();
    final index = circles.indexWhere((c) => c.id == circleId);
    if (index == -1) {
      throw const CircleException('Study circle no longer exists.');
    }

    final target = circles[index];
    final members = List<String>.from(target.memberIds);
    if (members.contains(userId)) {
      members.remove(userId);
    } else {
      if (target.isFull) {
        throw const CircleException('This study circle is currently full.');
      }
      members.add(userId);
    }

    circles[index] = target.copyWith(memberIds: members);
    await _saveCircles(circles);
    return circles;
  }

  Future<List<StudyCircle>> deleteCircle({
    required String circleId,
    required String userId,
  }) async {
    final circles = loadCircles();
    final index = circles.indexWhere((c) => c.id == circleId);
    if (index == -1) return circles;

    if (circles[index].createdById != userId) {
      throw const CircleException('Only the group creator can delete it.');
    }

    circles.removeAt(index);
    await _saveCircles(circles);
    return circles;
  }

  Future<void> _saveCircles(List<StudyCircle> circles) async {
    final encoded = jsonEncode(circles.map((c) => c.toJson()).toList());
    await _storage.setString(AppConstants.studyCirclesKey, encoded);
  }

  String _generateId() {
    final random = Random.secure();
    final bytes = List<int>.generate(10, (_) => random.nextInt(256));
    return 'sc_${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  List<StudyCircle> _seedCircles() {
    final baseDate = DateTime(2026, 12, 20);
    return [
      StudyCircle(
        id: 'seed_algo_cs3',
        name: 'Graph & DP Problem Solvers',
        subjectId: 'algorithms',
        classLevel: '3rd Year',
        sectionLabel: 'CS-301',
        description:
            'Weekly whiteboard practice for graphs, trees, and dynamic programming interviews.',
        meetingSchedule: 'Mon & Wed, 6:00 PM',
        maxMembers: 10,
        createdById: 'seed_host_1',
        createdByName: 'Aarav Mehta',
        memberIds: const ['m1', 'm2', 'm3', 'm4', 'm5', 'm6', 'm7'],
        createdAt: baseDate,
      ),
      StudyCircle(
        id: 'seed_math_2',
        name: 'Linear Algebra Study Lab',
        subjectId: 'mathematics',
        classLevel: '2nd Year',
        sectionLabel: 'MATH-204',
        description:
            'Collaborative problem sets covering eigenvalues, vector spaces, and proofs.',
        meetingSchedule: 'Tue & Thu, 4:30 PM',
        maxMembers: 12,
        createdById: 'seed_host_2',
        createdByName: 'Neha Verma',
        memberIds: const ['m1', 'm2', 'm3', 'm4', 'm5'],
        createdAt: baseDate.add(const Duration(days: 1)),
      ),
      StudyCircle(
        id: 'seed_uiux_all',
        name: 'UI/UX Critique & Portfolio Jam',
        subjectId: 'ui_ux',
        classLevel: AppConstants.allClassesLabel,
        sectionLabel: 'DES-LAB',
        description:
            'Share Figma prototypes, run quick usability critiques, and trade design systems tips.',
        meetingSchedule: 'Fri, 5:00 PM',
        maxMembers: 8,
        createdById: 'seed_host_3',
        createdByName: 'Riya Kapoor',
        memberIds: const ['m1', 'm2', 'm3', 'm4', 'm5', 'm6'],
        createdAt: baseDate.add(const Duration(days: 2)),
      ),
      StudyCircle(
        id: 'seed_aiml_grad',
        name: 'Applied ML Paper Reading',
        subjectId: 'ai_ml',
        classLevel: 'Graduate',
        sectionLabel: 'AI-502',
        description:
            'Break down one modern ML paper each week with hands-on notebook demos.',
        meetingSchedule: 'Sat, 11:00 AM',
        maxMembers: 15,
        createdById: 'seed_host_4',
        createdByName: 'Karthik Nair',
        memberIds: const ['m1', 'm2', 'm3', 'm4'],
        createdAt: baseDate.add(const Duration(days: 3)),
      ),
      StudyCircle(
        id: 'seed_mobile_3',
        name: 'Flutter App Builders Guild',
        subjectId: 'mobile_dev',
        classLevel: '3rd Year',
        sectionLabel: 'SEC-B',
        description:
            'Build cross-platform apps together, debug layouts, and share state management tips.',
        meetingSchedule: 'Wed, 7:00 PM',
        maxMembers: 10,
        createdById: 'seed_host_5',
        createdByName: 'Divya Rao',
        memberIds: const ['m1', 'm2', 'm3'],
        createdAt: baseDate.add(const Duration(days: 4)),
      ),
      StudyCircle(
        id: 'seed_physics_1',
        name: 'Mechanics & Optics Prep',
        subjectId: 'physics',
        classLevel: '1st Year',
        sectionLabel: 'PHY-101',
        description:
            'Concept reviews and numerical drills ahead of midterm lab exams.',
        meetingSchedule: 'Thu, 6:00 PM',
        maxMembers: 12,
        createdById: 'seed_host_6',
        createdByName: 'Rohan Iyer',
        memberIds: const ['m1', 'm2', 'm3', 'm4', 'm5', 'm6', 'm7', 'm8'],
        createdAt: baseDate.add(const Duration(days: 5)),
      ),
    ];
  }
}

final circlesRepositoryProvider = Provider<CirclesRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return CirclesRepository(storage);
});
