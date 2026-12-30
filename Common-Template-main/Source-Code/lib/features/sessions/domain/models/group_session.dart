/// Preset lead times (in minutes) available for session reminders.
const List<int> kReminderPresetsMinutes = [10, 15, 30, 60, 1440];

/// Formats a reminder lead time in minutes into a concise label.
String formatReminderLeadTime(int minutesBefore) {
  if (minutesBefore >= 1440) {
    final days = minutesBefore ~/ 1440;
    return days == 1 ? '1 day before' : '$days days before';
  }
  if (minutesBefore >= 60) {
    final hours = minutesBefore ~/ 60;
    return hours == 1 ? '1 hour before' : '$hours hours before';
  }
  return '$minutesBefore min before';
}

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
    this.reminderEnabled = false,
    this.reminderMinutesBefore = 15,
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
  final bool reminderEnabled;
  final int reminderMinutesBefore;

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

  DateTime get reminderAt =>
      scheduledAt.subtract(Duration(minutes: reminderMinutesBefore));

  String get reminderLabel => formatReminderLeadTime(reminderMinutesBefore);

  String get reminderTimeFormatted {
    final dt = reminderAt;
    final month = _monthShort[dt.month - 1];
    return '$month ${dt.day} • ${_formatClock(dt)}';
  }

  bool get isReminderDue {
    if (!reminderEnabled || isPast) return false;
    final now = DateTime.now();
    return !now.isBefore(reminderAt) && now.isBefore(endsAt);
  }

  String get countdownLabel {
    final now = DateTime.now();
    if (now.isAfter(endsAt)) return 'Ended';
    if (!now.isBefore(scheduledAt)) return 'In progress';
    final diff = scheduledAt.difference(now);
    if (diff.inDays >= 1) {
      final remHours = diff.inHours % 24;
      return remHours > 0
          ? 'Starts in ${diff.inDays}d ${remHours}h'
          : 'Starts in ${diff.inDays}d';
    }
    if (diff.inHours >= 1) {
      final remMins = diff.inMinutes % 60;
      return remMins > 0
          ? 'Starts in ${diff.inHours}h ${remMins}m'
          : 'Starts in ${diff.inHours}h';
    }
    final mins = diff.inMinutes <= 0 ? 1 : diff.inMinutes;
    return 'Starts in ${mins}m';
  }

  GroupSession copyWith({
    String? circleId,
    String? title,
    String? description,
    DateTime? scheduledAt,
    int? durationMinutes,
    String? locationOrLink,
    List<String>? attendeeIds,
    bool? reminderEnabled,
    int? reminderMinutesBefore,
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
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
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
        'reminderEnabled': reminderEnabled,
        'reminderMinutesBefore': reminderMinutesBefore,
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
      reminderEnabled: (json['reminderEnabled'] as bool?) ?? false,
      reminderMinutesBefore: (json['reminderMinutesBefore'] as int?) ?? 15,
    );
  }
}
