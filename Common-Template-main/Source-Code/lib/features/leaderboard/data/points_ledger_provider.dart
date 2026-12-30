import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';

/// Persists the chronological ledger of awarded contribution & helpfulness points.
class PointsLedgerRepository {
  PointsLedgerRepository(this._storage);

  final LocalStorageService _storage;

  List<PointAward> loadAwards() {
    final raw = _storage.getString(AppConstants.pointAwardsKey);
    if (raw == null || raw.isEmpty) {
      return _seedAwards();
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(PointAward.fromJson)
          .toList()
        ..sort((a, b) => b.awardedAt.compareTo(a.awardedAt));
    } on FormatException {
      return _seedAwards();
    }
  }

  Future<List<PointAward>> recordAward({
    required String studentId,
    required String studentName,
    required PointAwardReason reason,
    required String description,
    int? customPoints,
  }) async {
    final awards = loadAwards();
    final created = PointAward(
      id: _generateId(),
      studentId: studentId,
      studentName: studentName,
      reason: reason,
      points: customPoints ?? reason.defaultPoints,
      description: description.trim(),
      awardedAt: DateTime.now(),
    );

    final updated = [created, ...awards];
    // Keep the most recent 100 entries for compact local storage.
    final trimmed = updated.length > 100 ? updated.sublist(0, 100) : updated;
    await _storage.setString(
      AppConstants.pointAwardsKey,
      jsonEncode(trimmed.map((a) => a.toJson()).toList()),
    );
    return trimmed;
  }

  String _generateId() {
    final random = Random.secure();
    final bytes = List<int>.generate(8, (_) => random.nextInt(256));
    return 'pts_${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  List<PointAward> _seedAwards() {
    final now = DateTime.now();
    return [
      PointAward(
        id: 'seed_pts_1',
        studentId: 'm1',
        studentName: 'Aarav Mehta',
        reason: PointAwardReason.sessionHosted,
        points: PointAwardReason.sessionHosted.defaultPoints,
        description: 'Hosted "Dijkstra & Shortest Paths Workshop"',
        awardedAt: now.subtract(const Duration(hours: 3)),
      ),
      PointAward(
        id: 'seed_pts_2',
        studentId: 'm2',
        studentName: 'Neha Verma',
        reason: PointAwardReason.materialUploaded,
        points: PointAwardReason.materialUploaded.defaultPoints,
        description: 'Uploaded "Linear Algebra Quick Reference"',
        awardedAt: now.subtract(const Duration(hours: 6)),
      ),
      PointAward(
        id: 'seed_pts_3',
        studentId: 'm7',
        studentName: 'Ananya Das',
        reason: PointAwardReason.noteShared,
        points: PointAwardReason.noteShared.defaultPoints,
        description: 'Shared "Dijkstra & BFS Shortest Path Summary"',
        awardedAt: now.subtract(const Duration(hours: 9)),
      ),
      PointAward(
        id: 'seed_pts_4',
        studentId: 'm3',
        studentName: 'Riya Kapoor',
        reason: PointAwardReason.peerHelpfulVote,
        points: PointAwardReason.peerHelpfulVote.defaultPoints,
        description: 'Received helpful kudos on UI/UX checklist',
        awardedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }
}

final pointsLedgerRepositoryProvider = Provider<PointsLedgerRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return PointsLedgerRepository(storage);
});

/// Manages live contribution point award events.
class PointsLedgerNotifier extends Notifier<List<PointAward>> {
  @override
  List<PointAward> build() {
    return ref.watch(pointsLedgerRepositoryProvider).loadAwards();
  }

  Future<PointAward> awardPoints({
    required String studentId,
    required String studentName,
    required PointAwardReason reason,
    required String description,
    int? customPoints,
  }) async {
    final updated = await ref.read(pointsLedgerRepositoryProvider).recordAward(
          studentId: studentId,
          studentName: studentName,
          reason: reason,
          description: description,
          customPoints: customPoints,
        );
    state = updated;
    return updated.first;
  }

  /// Sums bonus points (goals, quizzes, daily activities) that aren't already
  /// derived from item collections inside `HelpfulnessCalculator`.
  Map<String, int> bonusPointsByStudent() {
    final totals = <String, int>{};
    for (final award in state) {
      if (award.reason.isBonusLedgerReason) {
        totals[award.studentId] = (totals[award.studentId] ?? 0) + award.points;
      }
    }
    return totals;
  }
}

final pointsLedgerProvider =
    NotifierProvider<PointsLedgerNotifier, List<PointAward>>(
  PointsLedgerNotifier.new,
);
