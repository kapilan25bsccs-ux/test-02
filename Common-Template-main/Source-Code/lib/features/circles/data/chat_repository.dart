import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/circles/domain/models/chat_message.dart';

/// Offline-first repository persisting group chat threads in [LocalStorageService].
class ChatRepository {
  ChatRepository(this._storage);

  final LocalStorageService _storage;

  Map<String, List<ChatMessage>> loadAllMessages() {
    final raw = _storage.getString(AppConstants.chatMessagesKey);
    if (raw == null || raw.isEmpty) {
      return _seedConversations();
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, List<ChatMessage>>{};
      for (final entry in decoded.entries) {
        final list = entry.value;
        if (list is List) {
          result[entry.key] = list
              .whereType<Map<String, dynamic>>()
              .map(ChatMessage.fromJson)
              .toList()
            ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
        }
      }
      return result;
    } on FormatException {
      return _seedConversations();
    }
  }

  List<ChatMessage> messagesForCircle(String circleId) {
    final all = loadAllMessages();
    return all[circleId] ?? const [];
  }

  Future<Map<String, List<ChatMessage>>> addMessage({
    required String circleId,
    required String senderId,
    required String senderName,
    required String text,
    bool isSystem = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return loadAllMessages();
    }

    final all = loadAllMessages();
    final thread = List<ChatMessage>.from(all[circleId] ?? const []);
    thread.add(
      ChatMessage(
        id: _generateId(),
        circleId: circleId,
        senderId: senderId,
        senderName: senderName,
        text: trimmed,
        sentAt: DateTime.now(),
        isSystem: isSystem,
      ),
    );
    all[circleId] = thread;
    await _saveAll(all);
    return all;
  }

  Future<Map<String, List<ChatMessage>>> deleteMessage({
    required String circleId,
    required String messageId,
    required String userId,
  }) async {
    final all = loadAllMessages();
    final thread = List<ChatMessage>.from(all[circleId] ?? const []);
    thread.removeWhere(
      (msg) => msg.id == messageId && msg.senderId == userId,
    );
    all[circleId] = thread;
    await _saveAll(all);
    return all;
  }

  Future<void> _saveAll(Map<String, List<ChatMessage>> all) async {
    final encoded = jsonEncode({
      for (final entry in all.entries)
        entry.key: entry.value.map((m) => m.toJson()).toList(),
    });
    await _storage.setString(AppConstants.chatMessagesKey, encoded);
  }

  String _generateId() {
    final random = Random.secure();
    final bytes = List<int>.generate(8, (_) => random.nextInt(256));
    return 'msg_${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  Map<String, List<ChatMessage>> _seedConversations() {
    final now = DateTime.now();
    return {
      'seed_algo_cs3': [
        ChatMessage(
          id: 'seed_msg_1',
          circleId: 'seed_algo_cs3',
          senderId: 'm1',
          senderName: 'Aarav Mehta',
          text:
              'Hey everyone! Tonight let us focus on BFS/DFS shortest-path problems.',
          sentAt: now.subtract(const Duration(hours: 3, minutes: 20)),
        ),
        ChatMessage(
          id: 'seed_msg_2',
          circleId: 'seed_algo_cs3',
          senderId: 'm7',
          senderName: 'Ananya Das',
          text:
              'Sounds good! I summarized the Dijkstra template if anyone wants a quick recap.',
          sentAt: now.subtract(const Duration(hours: 2, minutes: 55)),
        ),
        ChatMessage(
          id: 'seed_msg_3',
          circleId: 'seed_algo_cs3',
          senderId: 'm2',
          senderName: 'Neha Verma',
          text: 'Yes please share it before the 6:00 PM session!',
          sentAt: now.subtract(const Duration(hours: 1, minutes: 40)),
        ),
      ],
      'seed_math_2': [
        ChatMessage(
          id: 'seed_msg_4',
          circleId: 'seed_math_2',
          senderId: 'm2',
          senderName: 'Neha Verma',
          text:
              'Reminder: bring questions from Problem Set 4 on eigenvalues.',
          sentAt: now.subtract(const Duration(hours: 5, minutes: 10)),
        ),
        ChatMessage(
          id: 'seed_msg_5',
          circleId: 'seed_math_2',
          senderId: 'm4',
          senderName: 'Karthik Nair',
          text: 'Problem 3b tripped me up — happy to walk through it together.',
          sentAt: now.subtract(const Duration(hours: 4, minutes: 25)),
        ),
      ],
      'seed_uiux_all': [
        ChatMessage(
          id: 'seed_msg_6',
          circleId: 'seed_uiux_all',
          senderId: 'm3',
          senderName: 'Riya Kapoor',
          text:
              'Drop your Figma prototype links here before Friday critique jam!',
          sentAt: now.subtract(const Duration(hours: 6)),
        ),
      ],
      'seed_aiml_grad': [
        ChatMessage(
          id: 'seed_msg_7',
          circleId: 'seed_aiml_grad',
          senderId: 'm4',
          senderName: 'Karthik Nair',
          text:
              'This Saturday we are reviewing attention efficiency techniques.',
          sentAt: now.subtract(const Duration(hours: 8)),
        ),
      ],
      'seed_mobile_3': [
        ChatMessage(
          id: 'seed_msg_8',
          circleId: 'seed_mobile_3',
          senderId: 'm5',
          senderName: 'Divya Rao',
          text:
              'Anyone experimenting with Riverpod 3 and GoRouter shells this week?',
          sentAt: now.subtract(const Duration(hours: 2, minutes: 10)),
        ),
      ],
      'seed_physics_1': [
        ChatMessage(
          id: 'seed_msg_9',
          circleId: 'seed_physics_1',
          senderId: 'm6',
          senderName: 'Rohan Iyer',
          text: 'Posted the optics formula sheet to prepare for Thursday lab.',
          sentAt: now.subtract(const Duration(hours: 4)),
        ),
      ],
    };
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return ChatRepository(storage);
});
