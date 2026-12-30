import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/features/circles/data/chat_repository.dart';
import 'package:study_circle/features/circles/domain/models/chat_message.dart';

/// Manages group chat threads keyed by `circleId`.
class ChatNotifier extends Notifier<Map<String, List<ChatMessage>>> {
  @override
  Map<String, List<ChatMessage>> build() {
    final repository = ref.watch(chatRepositoryProvider);
    return repository.loadAllMessages();
  }

  List<ChatMessage> messagesFor(String circleId) {
    return state[circleId] ?? const [];
  }

  Future<void> sendMessage({
    required String circleId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final updated = await ref.read(chatRepositoryProvider).addMessage(
          circleId: circleId,
          senderId: senderId,
          senderName: senderName,
          text: text,
        );
    state = Map<String, List<ChatMessage>>.from(updated);
  }

  /// Records an incoming message from another group member (e.g., live sync or peer reply).
  Future<void> receiveMessage({
    required String circleId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final updated = await ref.read(chatRepositoryProvider).addMessage(
          circleId: circleId,
          senderId: senderId,
          senderName: senderName,
          text: text,
        );
    state = Map<String, List<ChatMessage>>.from(updated);
  }

  Future<void> deleteMessage({
    required String circleId,
    required String messageId,
    required String userId,
  }) async {
    final updated = await ref.read(chatRepositoryProvider).deleteMessage(
          circleId: circleId,
          messageId: messageId,
          userId: userId,
        );
    state = Map<String, List<ChatMessage>>.from(updated);
  }
}

final chatProvider =
    NotifierProvider<ChatNotifier, Map<String, List<ChatMessage>>>(
  ChatNotifier.new,
);
