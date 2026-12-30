/// Core application constants and layout tokens for StudyCircle.
abstract final class AppConstants {
  static const String appName = 'StudyCircle';
  static const String appTagline = 'Collaborate, focus, and grow together';
  static const String appVersion = '1.0.0';

  // Local storage keys (SharedPreferences)
  static const String themeModeKey = 'study_circle.theme_mode';
  static const String registeredStudentsKey = 'study_circle.registered_students';
  static const String currentStudentIdKey = 'study_circle.current_student_id';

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
}
