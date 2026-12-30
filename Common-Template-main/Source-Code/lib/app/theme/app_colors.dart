import 'package:material_ui/material_ui.dart';

/// Brand and semantic color tokens for StudyCircle.
abstract final class AppColors {
  // Primary academic indigo seed
  static const Color seed = Color(0xFF4F46E5);

  // Secondary & accent tones
  static const Color tealAccent = Color(0xFF0D9488);
  static const Color amberAccent = Color(0xFFD97706);

  // Light neutrals
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOutline = Color(0xFFE2E8F0);

  // Brand & splash gradient tones
  static const Color splashStartLight = Color(0xFF312E81);
  static const Color splashMidLight = Color(0xFF4F46E5);
  static const Color splashEndLight = Color(0xFF0F766E);

  static const Color splashStartDark = Color(0xFF0F172A);
  static const Color splashMidDark = Color(0xFF1E1B4B);
  static const Color splashEndDark = Color(0xFF115E59);

  // Dark neutrals
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkOutline = Color(0xFF334155);
}
