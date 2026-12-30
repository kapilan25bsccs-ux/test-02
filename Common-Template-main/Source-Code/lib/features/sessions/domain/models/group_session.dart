/// Represents a scheduled study session for a Study Circle.
class GroupSession {
  const GroupSession({
    required this.id,
    required this.circleId,
    required this.title,
    required this.description,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.locationOrLink,
    required this.createdById,
    required this.createdByName,
    required this.attendeeIds,
    required this.createdAt,
  });

  final String id;
  final String circleId;
  final String title;
  final String description;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String locationOrLink;
  final String createdById;
  final String createdByName;
  final List<String> attendeeIds;
  final DateTime createdAt;

  static const _monthShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  DateTime get endsAt => scheduledAt.add(Duration(minutes: durationMinutes));

  bool get isPast => endsAt.isBefore(DateTime.now());

  bool isAttending(String? userId) =>
      userId != null && attendeeIds.contains(userId);

  bool isHost(String? userId) => userId != null && createdById == userId;

  int get attendeeCount => attendeeIds.length;

  String get monthBadge => _monthShort[scheduledAt.month - 1].toUpperCase();

  String get dayBadge => scheduledAt.day.toString().padLeft(2, '0');

  String get dateLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sessionDay =
        DateTime(scheduledAt.year, scheduledAt.month, scheduledAt.day);
    final diff = sessionDay.difference(today).inDays;
    final formatted =
        '${_monthShort[scheduledAt.month - 1]} ${scheduledAt.day}, ${scheduledAt.year}';
    if (diff == 0) return 'Today • $formatted';
    if (diff == 1) return 'Tomorrow • $formatted';
    return formatted;
  }

  String _formatClock(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final suffix = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }

  String get timeRangeLabel =>
      '${_formatClock(scheduledAt)} – ${_formatClock(endsAt)}';

  String get durationLabel {
    if (durationMinutes < 60) return '${durationMinutes}m';
    final h = durationMinutes ~/ 60;
    final m = durationMinutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  GroupSession copyWith({
    String? circleId,
    String? title,
    String? description,
    DateTime? scheduledAt,
    int? durationMinutes,
    String? locationOrLink,
    List<String>? attendeeIds,
  }) {
    return GroupSession(
      id: id,
      circleId: circleId ?? this.circleId,
      title: title ?? this.title,
      description: description ?? this.description,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      locationOrLink: locationOrLink ?? this.locationOrLink,
      createdById: createdById,
      createdByName: createdByName,
      attendeeIds: attendeeIds ?? this.attendeeIds,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'circleId': circleId,
        'title': title,
        'description': description,
        'scheduledAt': scheduledAt.toIso8601String(),
        'durationMinutes': durationMinutes,
        'locationOrLink': locationOrLink,
        'createdById': createdById,
        'createdByName': createdByName,
        'attendeeIds': attendeeIds,
        'createdAt': createdAt.toIso8601String(),
      };

  factory GroupSession.fromJson(Map<String, dynamic> json) {
    final rawAttendees = json['attendeeIds'];
    return GroupSession(
      id: json['id'] as String,
      circleId: json['circleId'] as String,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      durationMinutes: (json['durationMinutes'] as int?) ?? 60,
      locationOrLink: (json['locationOrLink'] as String?) ?? '',
      createdById: json['createdById'] as String,
      createdByName: json['createdByName'] as String,
      attendeeIds: rawAttendees is List
          ? rawAttendees.whereType<String>().toList()
          : const [],
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
