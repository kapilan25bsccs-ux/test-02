/// Represents a single message inside a Study Circle group chat.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.circleId,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.sentAt,
    this.isSystem = false,
  });

  final String id;
  final String circleId;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime sentAt;
  final bool isSystem;

  String get initials {
    final parts = senderName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'circleId': circleId,
        'senderId': senderId,
        'senderName': senderName,
        'text': text,
        'sentAt': sentAt.toIso8601String(),
        'isSystem': isSystem,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      circleId: json['circleId'] as String,
      senderId: json['senderId'] as String,
      senderName: json['senderName'] as String,
      text: json['text'] as String,
      sentAt: DateTime.parse(json['sentAt'] as String),
      isSystem: (json['isSystem'] as bool?) ?? false,
    );
  }
}
