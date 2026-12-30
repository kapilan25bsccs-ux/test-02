import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';

/// Persists peer helpfulness endorsements ("kudos") in [LocalStorageService].
class KudosRepository {
  KudosRepository(this._storage);

  final LocalStorageService _storage;

  Map<String, int> loadKudos() {
    final raw = _storage.getString(AppConstants.helpfulnessKudosKey);
    if (raw == null || raw.isEmpty) return {};

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final entry in decoded.entries)
          if (entry.value is int) entry.key: entry.value as int,
      };
    } on FormatException {
      return {};
    }
  }

  Future<Map<String, int>> giveHelpfulVote(String studentId) async {
    final current = loadKudos();
    current[studentId] = (current[studentId] ?? 0) + 1;
    await _storage.setString(
      AppConstants.helpfulnessKudosKey,
      jsonEncode(current),
    );
    return current;
  }
}

final kudosRepositoryProvider = Provider<KudosRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return KudosRepository(storage);
});

/// Manages live peer helpfulness vote counts.
class KudosNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() {
    return ref.watch(kudosRepositoryProvider).loadKudos();
  }

  Future<void> giveHelpfulVote(String studentId) async {
    final updated =
        await ref.read(kudosRepositoryProvider).giveHelpfulVote(studentId);
    state = Map<String, int>.from(updated);
  }
}

final kudosProvider = NotifierProvider<KudosNotifier, Map<String, int>>(
  KudosNotifier.new,
);
