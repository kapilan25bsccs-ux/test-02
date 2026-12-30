/// Core application constants and layout tokens for StudyCircle.
abstract final class AppConstants {
  static const String appName = 'StudyCircle';
  static const String appTagline = 'Collaborate, focus, and grow together';
  static const String appVersion = '1.0.0';

  // Local storage keys (SharedPreferences)
  static const String themeModeKey = 'study_circle.theme_mode';
  static const String registeredStudentsKey = 'study_circle.registered_students';
  static const String currentStudentIdKey = 'study_circle.current_student_id';
  static const String teacherLockoutKey = 'study_circle.teacher_lockout';
  static const String studyCirclesKey = 'study_circle.circles';
  static const String chatMessagesKey = 'study_circle.chat_messages';
  static const String studyNotesKey = 'study_circle.notes';
  static const String studyMaterialsKey = 'study_circle.materials';
  static const String quizAttemptsKey = 'study_circle.quiz_attempts';
  static const String weeklyGoalsKey = 'study_circle.weekly_goals';
  static const String dailyActivitiesKey = 'study_circle.daily_activities';
  static const String groupSessionsKey = 'study_circle.group_sessions';
  static const String helpfulnessKudosKey = 'study_circle.helpfulness_kudos';
  static const String pointAwardsKey = 'study_circle.point_awards';

  // Spacing tokens
  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 16;
  static const double spacingLg = 24;
  static const double spacingXl = 32;

  // Layout breakpoints
  static const double wideBreakpoint = 720;

  // Border radii
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;

  // Shared academic profile options
  static const List<String> departments = <String>[
    'Computer Science',
    'Data Science',
    'Mathematics',
    'Electronics & ECE',
    'Mechanical',
    'Civil',
    'Design',
    'Business',
    'Other',
  ];

  static const List<String> yearLevels = <String>[
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year',
    'Graduate',
  ];

  static const String allClassesLabel = 'All Classes';

  static const List<String> studyInterests = <String>[
    'Algorithms',
    'AI & ML',
    'Web Dev',
    'Mobile Dev',
    'Data Science',
    'Mathematics',
    'UI/UX Design',
    'Cybersecurity',
    'Databases',
    'Cloud',
  ];
}
