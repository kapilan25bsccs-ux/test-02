import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/auth/domain/models/student_user.dart';
import 'package:study_circle/features/auth/presentation/screens/teacher_login_screen.dart';

void main() {
  group('Teacher AuthRepository security', () {
    late SharedPreferences prefs;
    late AuthRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = AuthRepository(LocalStorageService(prefs));
    });

    test('registers teacher with stretched salted hash and isolates roles',
        () async {
      final teacher = await repo.registerTeacher(
        fullName: 'Dr. Meera Nair',
        email: 'Meera.Nair@University.edu',
        employeeId: 'fac-2026',
        department: 'Computer Science',
        specialization: 'Algorithms & Theory',
        password: 'FacultyPass99!',
      );

      expect(teacher.role, UserRole.teacher);
      expect(teacher.isTeacher, isTrue);
      expect(teacher.employeeId, 'FAC-2026');
      expect(teacher.email, 'meera.nair@university.edu');
      expect(
        prefs.getString(AppConstants.registeredStudentsKey),
        isNot(contains('FacultyPass99!')),
      );

      // Teacher cannot sign in through Student login.
      await repo.logout();
      expect(
        () => repo.login(
          email: 'meera.nair@university.edu',
          password: 'FacultyPass99!',
        ),
        throwsA(isA<AuthException>()),
      );

      // Student cannot sign in through Teacher login.
      await repo.register(
        fullName: 'Priya Sharma',
        email: 'priya@university.edu',
        department: 'Computer Science',
        yearLevel: '3rd Year',
        password: 'StudyPass12!',
      );
      await repo.logout();
      expect(
        () => repo.loginTeacher(
          email: 'priya@university.edu',
          employeeId: 'FAC-2026',
          password: 'StudyPass12!',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('verifies Faculty ID, rejects wrong credentials, and enforces lockout',
        () async {
      await repo.registerTeacher(
        fullName: 'Dr. Meera Nair',
        email: 'meera@university.edu',
        employeeId: 'FAC-2026',
        department: 'Computer Science',
        specialization: 'Algorithms',
        password: 'FacultyPass99!',
      );
      await repo.logout();

      // Wrong Faculty ID fails even with correct password.
      expect(
        () => repo.loginTeacher(
          email: 'meera@university.edu',
          employeeId: 'FAC-WRONG',
          password: 'FacultyPass99!',
        ),
        throwsA(isA<AuthException>()),
      );

      // Trigger lockout on 5th consecutive failed attempt.
      for (var i = 0; i < AuthRepository.maxTeacherAttempts - 1; i++) {
        await expectLater(
          () => repo.loginTeacher(
            email: 'meera@university.edu',
            employeeId: 'FAC-2026',
            password: 'WrongPassword1!',
          ),
          throwsA(isA<AuthException>()),
        );
      }

      expect(repo.getTeacherLockoutRemainingSeconds(), greaterThan(0));

      // Even valid credentials are blocked during lockout.
      expect(
        () => repo.loginTeacher(
          email: 'meera@university.edu',
          employeeId: 'FAC-2026',
          password: 'FacultyPass99!',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('rejects duplicate Faculty ID across teacher accounts', () async {
      await repo.registerTeacher(
        fullName: 'Dr. Meera Nair',
        email: 'meera@university.edu',
        employeeId: 'FAC-2026',
        department: 'Computer Science',
        specialization: 'Algorithms',
        password: 'FacultyPass99!',
      );

      expect(
        () => repo.registerTeacher(
          fullName: 'Prof. Vikram Rao',
          email: 'vikram@university.edu',
          employeeId: 'fac-2026',
          department: 'Mathematics',
          specialization: 'Algebra',
          password: 'FacultyPass88!',
        ),
        throwsA(isA<AuthException>()),
      );
    });
  });

  testWidgets('TeacherLoginScreen renders security portal and validates inputs',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: TeacherLoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SECURE FACULTY PORTAL'), findsOneWidget);
    expect(find.text('Teacher Login'), findsOneWidget);
    expect(find.text('Faculty / Employee ID'), findsOneWidget);

    // Empty submit shows inline validation errors.
    await tester.tap(find.text('Secure Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your faculty email'), findsOneWidget);
    expect(find.text('Please enter your Faculty ID'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    // Toggle to Faculty Registration tab.
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.text('Faculty Registration'), findsOneWidget);
    expect(find.text('Specialization / Subject Area'), findsOneWidget);
  });
}
