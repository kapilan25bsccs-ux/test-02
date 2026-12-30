import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/widgets/app_shell.dart';
import 'package:study_circle/features/circles/presentation/screens/circles_screen.dart';
import 'package:study_circle/features/focus/presentation/screens/focus_screen.dart';
import 'package:study_circle/features/home/presentation/screens/home_screen.dart';
import 'package:study_circle/features/notes/presentation/screens/notes_screen.dart';
import 'package:study_circle/features/planner/presentation/screens/planner_screen.dart';
import 'package:study_circle/features/profile/presentation/screens/profile_screen.dart';
import 'package:study_circle/features/splash/presentation/screens/splash_screen.dart';

/// Named route path constants for StudyCircle.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String home = '/home';
  static const String circles = '/circles';
  static const String focus = '/focus';
  static const String profile = '/profile';
  static const String planner = '/planner';
  static const String notes = '/notes';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.planner,
        builder: (context, state) => const PlannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.notes,
        builder: (context, state) => const NotesScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                pageBuilder: (context, state) => CustomTransitionPage<void>(
                  key: state.pageKey,
                  transitionDuration: const Duration(milliseconds: 450),
                  transitionsBuilder: (context, animation, _, child) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  child: const HomeScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.circles,
                builder: (context, state) => const CirclesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.focus,
                builder: (context, state) => const FocusScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
