import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/widgets/app_shell.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/auth/presentation/screens/login_screen.dart';
import 'package:study_circle/features/auth/presentation/screens/register_screen.dart';
import 'package:study_circle/features/auth/presentation/screens/teacher_login_screen.dart';
import 'package:study_circle/features/circles/presentation/screens/circle_chat_screen.dart';
import 'package:study_circle/features/circles/presentation/screens/circle_detail_screen.dart';
import 'package:study_circle/features/circles/presentation/screens/circle_members_screen.dart';
import 'package:study_circle/features/circles/presentation/screens/circles_screen.dart';
import 'package:study_circle/features/circles/presentation/screens/create_circle_screen.dart';
import 'package:study_circle/features/daily_study/presentation/screens/daily_study_screen.dart';
import 'package:study_circle/features/focus/presentation/screens/focus_screen.dart';
import 'package:study_circle/features/home/presentation/screens/home_screen.dart';
import 'package:study_circle/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:study_circle/features/materials/presentation/screens/add_material_screen.dart';
import 'package:study_circle/features/materials/presentation/screens/study_materials_screen.dart';
import 'package:study_circle/features/notes/presentation/screens/note_detail_screen.dart';
import 'package:study_circle/features/notes/presentation/screens/notes_screen.dart';
import 'package:study_circle/features/notes/presentation/screens/upload_note_screen.dart';
import 'package:study_circle/features/planner/presentation/screens/planner_screen.dart';
import 'package:study_circle/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:study_circle/features/profile/presentation/screens/profile_screen.dart';
import 'package:study_circle/features/progress/presentation/screens/progress_tracker_screen.dart';
import 'package:study_circle/features/quiz/presentation/screens/quiz_hub_screen.dart';
import 'package:study_circle/features/quiz/presentation/screens/quiz_play_screen.dart';
import 'package:study_circle/features/quiz/presentation/screens/quiz_results_screen.dart';
import 'package:study_circle/features/sessions/presentation/screens/group_sessions_screen.dart';
import 'package:study_circle/features/sessions/presentation/screens/session_detail_screen.dart';
import 'package:study_circle/features/splash/presentation/screens/splash_screen.dart';
import 'package:study_circle/features/subjects/presentation/screens/subject_selection_screen.dart';

/// Named route path constants for StudyCircle.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String teacherLogin = '/login/teacher';
  static const String register = '/register';
  static const String home = '/home';
  static const String circles = '/circles';
  static const String createCircle = '/circles/create';
  static const String circleDetail = '/circles/:circleId';
  static const String circleMembers = '/circles/:circleId/members';
  static const String circleChat = '/circles/:circleId/chat';

  static String circleDetailPath(String circleId) => '/circles/$circleId';
  static String circleMembersPath(String circleId) =>
      '/circles/$circleId/members';
  static String circleChatPath(String circleId) => '/circles/$circleId/chat';
  static const String focus = '/focus';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String planner = '/planner';
  static const String notes = '/notes';
  static const String uploadNote = '/notes/upload';
  static const String noteDetail = '/notes/:noteId';
  static const String materials = '/materials';
  static const String addMaterial = '/materials/add';
  static const String quizzes = '/quizzes';
  static const String quizPlay = '/quizzes/:quizId';
  static const String quizResults = '/quizzes/:quizId/results';
  static const String dailyStudy = '/daily-study';
  static const String sessions = '/sessions';
  static const String sessionDetail = '/sessions/:sessionId';
  static const String progress = '/progress';
  static const String leaderboard = '/leaderboard';
  static const String subjects = '/subjects';

  static String sessionsForCirclePath(String circleId) =>
      '/sessions?circleId=$circleId';
  static String sessionDetailPath(String sessionId) => '/sessions/$sessionId';

  static String notesForCirclePath(String circleId) =>
      '/notes?circleId=$circleId';
  static String uploadNotePath({String? circleId}) =>
      circleId == null ? '/notes/upload' : '/notes/upload?circleId=$circleId';
  static String noteDetailPath(String noteId) => '/notes/$noteId';
  static String addMaterialPath({String? subjectId}) => subjectId == null
      ? '/materials/add'
      : '/materials/add?subjectId=$subjectId';
  static String quizPlayPath(String quizId) => '/quizzes/$quizId';
  static String quizResultsPath(String quizId) => '/quizzes/$quizId/results';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (location == AppRoutes.splash) return null;

      final isAuthenticated = ref.read(authProvider).isAuthenticated;
      final isAuthRoute = location == AppRoutes.login ||
          location == AppRoutes.teacherLogin ||
          location == AppRoutes.register;

      if (!isAuthenticated && !isAuthRoute) {
        return AppRoutes.login;
      }
      if (isAuthenticated && isAuthRoute) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (context, animation, _, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.teacherLogin,
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (context, animation, _, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          child: const TeacherLoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          transitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (context, animation, _, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.planner,
        builder: (context, state) => const PlannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.notes,
        builder: (context, state) => NotesScreen(
          initialCircleId: state.uri.queryParameters['circleId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.uploadNote,
        builder: (context, state) => UploadNoteScreen(
          initialCircleId: state.uri.queryParameters['circleId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.noteDetail,
        builder: (context, state) => NoteDetailScreen(
          noteId: state.pathParameters['noteId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.materials,
        builder: (context, state) => const StudyMaterialsScreen(),
      ),
      GoRoute(
        path: AppRoutes.addMaterial,
        builder: (context, state) => AddMaterialScreen(
          initialSubjectId: state.uri.queryParameters['subjectId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.quizzes,
        builder: (context, state) => const QuizHubScreen(),
      ),
      GoRoute(
        path: AppRoutes.quizPlay,
        builder: (context, state) => QuizPlayScreen(
          quizId: state.pathParameters['quizId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.quizResults,
        builder: (context, state) => QuizResultsScreen(
          quizId: state.pathParameters['quizId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.dailyStudy,
        builder: (context, state) => const DailyStudyScreen(),
      ),
      GoRoute(
        path: AppRoutes.sessions,
        builder: (context, state) => GroupSessionsScreen(
          initialCircleId: state.uri.queryParameters['circleId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.sessionDetail,
        builder: (context, state) => SessionDetailScreen(
          sessionId: state.pathParameters['sessionId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.progress,
        builder: (context, state) => const ProgressTrackerScreen(),
      ),
      GoRoute(
        path: AppRoutes.leaderboard,
        builder: (context, state) => const LeaderboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.subjects,
        builder: (context, state) => const SubjectSelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.createCircle,
        builder: (context, state) => const CreateCircleScreen(),
      ),
      GoRoute(
        path: AppRoutes.circleDetail,
        builder: (context, state) => CircleDetailScreen(
          circleId: state.pathParameters['circleId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.circleMembers,
        builder: (context, state) => CircleMembersScreen(
          circleId: state.pathParameters['circleId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.circleChat,
        builder: (context, state) => CircleChatScreen(
          circleId: state.pathParameters['circleId'] ?? '',
        ),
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
