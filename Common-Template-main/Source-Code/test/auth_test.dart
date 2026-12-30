import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/core/utils/form_validators.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';

void main() {
  group('FormValidators', () {
    test('validates student names', () {
      expect(FormValidators.fullName(''), isNotNull);
      expect(FormValidators.fullName('A'), isNotNull);
      expect(FormValidators.fullName('1234'), isNotNull);
      expect(FormValidators.fullName('Priya Sharma'), isNull);
    });

    test('validates student emails', () {
      expect(FormValidators.email(''), isNotNull);
      expect(FormValidators.email('not-an-email'), isNotNull);
      expect(FormValidators.email('priya@university.edu'), isNull);
    });

    test('validates strong passwords and confirmation', () {
      expect(FormValidators.strongPassword('short'), isNotNull);
      expect(FormValidators.strongPassword('alllowercase1'), isNotNull);
      expect(FormValidators.strongPassword('ALLUPPERCASE1'), isNotNull);
      expect(FormValidators.strongPassword('NoNumbersHere'), isNotNull);
      expect(FormValidators.strongPassword('StudyPass1'), isNull);

      expect(
        FormValidators.confirmPassword('Different1', 'StudyPass1'),
        isNotNull,
      );
      expect(
        FormValidators.confirmPassword('StudyPass1', 'StudyPass1'),
        isNull,
      );
    });

    test('validates optional phone number and student ID', () {
      expect(FormValidators.optionalPhone(''), isNull);
      expect(FormValidators.optionalPhone('abc'), isNotNull);
      expect(FormValidators.optionalPhone('+91 98765 43210'), isNull);

      expect(FormValidators.optionalStudentId(''), isNull);
      expect(FormValidators.optionalStudentId('A'), isNotNull);
      expect(FormValidators.optionalStudentId('CS2024-042'), isNull);
    });
  });

  group('AuthRepository', () {
    late SharedPreferences prefs;
    late AuthRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repository = AuthRepository(LocalStorageService(prefs));
    });

    test('registers user with salted hash and restores session', () async {
      final user = await repository.register(
        fullName: 'Priya Sharma',
        email: 'Priya@University.edu',
        department: 'Computer Science',
        yearLevel: '3rd Year',
        password: 'StudyPass1',
      );

      expect(user.email, 'priya@university.edu');
      expect(user.passwordHash, isNot('StudyPass1'));
      expect(user.salt, isNotEmpty);
      expect(
        prefs.getString(AppConstants.registeredStudentsKey),
        isNot(contains('StudyPass1')),
      );

      expect(repository.getCurrentUser()?.id, user.id);
    });

    test('rejects duplicate registration email', () async {
      await repository.register(
        fullName: 'Priya Sharma',
        email: 'priya@university.edu',
        department: 'Computer Science',
        yearLevel: '3rd Year',
        password: 'StudyPass1',
      );

      expect(
        () => repository.register(
          fullName: 'Another Student',
          email: 'PRIYA@university.edu',
          department: 'Mathematics',
          yearLevel: '2nd Year',
          password: 'StudyPass2',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('logs in, rejects bad password, and logs out', () async {
      await repository.register(
        fullName: 'Priya Sharma',
        email: 'priya@university.edu',
        department: 'Computer Science',
        yearLevel: '3rd Year',
        password: 'StudyPass1',
      );
      await repository.logout();
      expect(repository.getCurrentUser(), isNull);

      expect(
        () => repository.login(
          email: 'priya@university.edu',
          password: 'WrongPassword1',
        ),
        throwsA(isA<AuthException>()),
      );

      final signedIn = await repository.login(
        email: 'priya@university.edu',
        password: 'StudyPass1',
      );
      expect(signedIn.fullName, 'Priya Sharma');
      expect(repository.getCurrentUser()?.id, signedIn.id);
    });

    test('updates personal details and profile photo', () async {
      final user = await repository.register(
        fullName: 'Priya Sharma',
        email: 'priya@university.edu',
        department: 'Computer Science',
        yearLevel: '3rd Year',
        password: 'StudyPass1',
      );

      final updated = await repository.updateProfile(
        userId: user.id,
        fullName: 'Priya K. Sharma',
        department: 'Data Science',
        yearLevel: '4th Year',
        studentId: 'DS2024-019',
        phoneNumber: '+91 98765 43210',
        university: 'National Tech University',
        bio: 'Focused on ML and algorithms.',
        interests: ['AI & ML', 'Algorithms'],
        photoBase64: 'YWJj',
        updatePhoto: true,
      );

      expect(updated.fullName, 'Priya K. Sharma');
      expect(updated.studentId, 'DS2024-019');
      expect(updated.interests, ['AI & ML', 'Algorithms']);
      expect(updated.photoBytes, isNotNull);

      final removed = await repository.updatePhoto(
        userId: user.id,
        photoBase64: null,
      );
      expect(removed.photoBase64, isNull);
      expect(repository.getCurrentUser()?.fullName, 'Priya K. Sharma');
    });

    test('saves and restores selected subjects', () async {
      final user = await repository.register(
        fullName: 'Priya Sharma',
        email: 'priya@university.edu',
        department: 'Computer Science',
        yearLevel: '3rd Year',
        password: 'StudyPass1',
      );

      final updated = await repository.updateSubjects(
        userId: user.id,
        subjectIds: ['algorithms', 'ai_ml', 'mathematics'],
      );
      expect(updated.selectedSubjects, ['algorithms', 'ai_ml', 'mathematics']);
      expect(
        repository.getCurrentUser()?.selectedSubjects,
        ['algorithms', 'ai_ml', 'mathematics'],
      );
    });
  });
}
