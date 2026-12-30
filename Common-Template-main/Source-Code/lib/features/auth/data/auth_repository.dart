import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/domain/models/student_user.dart';

/// User-facing exception thrown for authentication errors.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Offline-first student authentication repository backed by [LocalStorageService].
///
/// Passwords are never stored in plain text — each account receives a random
/// per-user salt and a SHA-256 digest.
class AuthRepository {
  AuthRepository(this._storage);

  static const int maxTeacherAttempts = 5;
  static const Duration teacherLockoutDuration = Duration(seconds: 30);

  // Local offline-preview faculty credentials (hashed before storage).
  static const String demoTeacherEmail = 'faculty@studycircle.edu';
  static const String demoTeacherEmployeeId = 'FAC-2026';

  final LocalStorageService _storage;

  StudentUser? getCurrentUser() {
    final currentId = _storage.getString(AppConstants.currentStudentIdKey);
    if (currentId == null || currentId.isEmpty) return null;

    final users = _loadUsers();
    for (final user in users) {
      if (user.id == currentId) return user;
    }
    return null;
  }

  StudentUser? getUserById(String id) {
    final users = _loadUsers();
    for (final user in users) {
      if (user.id == id) return user;
    }
    return null;
  }

  Future<StudentUser> register({
    required String fullName,
    required String email,
    required String department,
    required String yearLevel,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = _loadUsers();

    final exists = users.any((u) => u.email.toLowerCase() == normalizedEmail);
    if (exists) {
      throw const AuthException(
        'An account with this email already exists. Try signing in instead.',
      );
    }

    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final user = StudentUser(
      id: _generateId(),
      fullName: fullName.trim(),
      email: normalizedEmail,
      department: department.trim(),
      yearLevel: yearLevel.trim(),
      passwordHash: hash,
      salt: salt,
      createdAt: DateTime.now(),
    );

    users.add(user);
    await _saveUsers(users);
    await _storage.setString(AppConstants.currentStudentIdKey, user.id);
    return user;
  }

  Future<StudentUser> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = _loadUsers();

    StudentUser? match;
    for (final user in users) {
      if (user.email.toLowerCase() == normalizedEmail) {
        match = user;
        break;
      }
    }

    if (match == null || match.isTeacher) {
      throw const AuthException('Invalid email or password.');
    }

    final candidateHash = _hashPassword(password, match.salt);
    if (!_constantTimeEquals(candidateHash, match.passwordHash)) {
      throw const AuthException('Invalid email or password.');
    }

    await _storage.setString(AppConstants.currentStudentIdKey, match.id);
    return match;
  }

  /// Registers a new verified teacher account with salted key-stretched hashing.
  Future<StudentUser> registerTeacher({
    required String fullName,
    required String email,
    required String employeeId,
    required String department,
    required String specialization,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedEmployeeId = employeeId.trim().toUpperCase();
    final users = _loadUsers();

    final emailTaken =
        users.any((u) => u.email.toLowerCase() == normalizedEmail);
    if (emailTaken) {
      throw const AuthException(
        'An account with this email already exists. Try signing in instead.',
      );
    }

    final idTaken = users.any(
      (u) =>
          u.isTeacher &&
          u.employeeId.trim().toUpperCase() == normalizedEmployeeId,
    );
    if (idTaken) {
      throw const AuthException(
        'This Faculty ID is already registered.',
      );
    }

    final salt = _generateSalt();
    final hash = _hashPasswordStretched(password, salt);
    final teacher = StudentUser(
      id: _generateId(),
      fullName: fullName.trim(),
      email: normalizedEmail,
      department: department.trim(),
      yearLevel: 'Faculty',
      passwordHash: hash,
      salt: salt,
      createdAt: DateTime.now(),
      role: UserRole.teacher,
      employeeId: normalizedEmployeeId,
      specialization: specialization.trim(),
      bio: 'Faculty mentor in ${department.trim()}.',
    );

    users.add(teacher);
    await _saveUsers(users);
    await _storage.setString(AppConstants.currentStudentIdKey, teacher.id);
    await _clearTeacherLockout();
    return teacher;
  }

  /// Returns remaining lockout seconds for teacher login (`0` if unlocked).
  int getTeacherLockoutRemainingSeconds() {
    final raw = _storage.getString(AppConstants.teacherLockoutKey);
    if (raw == null || raw.isEmpty) return 0;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final lockedUntilIso = decoded['lockedUntil'] as String?;
      if (lockedUntilIso == null) return 0;
      final lockedUntil = DateTime.parse(lockedUntilIso);
      final diff = lockedUntil.difference(DateTime.now()).inSeconds;
      return diff > 0 ? diff : 0;
    } on FormatException {
      return 0;
    }
  }

  /// Secure teacher sign-in verifying email, Faculty/Employee ID, stretched
  /// password hash (constant-time compare), and brute-force lockout protection.
  Future<StudentUser> loginTeacher({
    required String email,
    required String employeeId,
    required String password,
  }) async {
    final remaining = getTeacherLockoutRemainingSeconds();
    if (remaining > 0) {
      throw AuthException(
        'Too many failed attempts. Try again in ${remaining}s.',
      );
    }

    final normalizedEmail = email.trim().toLowerCase();
    final normalizedEmployeeId = employeeId.trim().toUpperCase();
    final users = _loadUsers();

    StudentUser? match;
    for (final user in users) {
      if (user.isTeacher && user.email.toLowerCase() == normalizedEmail) {
        match = user;
        break;
      }
    }

    if (match == null) {
      await _recordTeacherFailedAttempt();
      throw const AuthException(
        'Invalid faculty email, Faculty ID, or password.',
      );
    }

    final idMatches = _constantTimeEquals(
      match.employeeId.trim().toUpperCase(),
      normalizedEmployeeId,
    );
    final candidateHash = _hashPasswordStretched(password, match.salt);
    final passwordMatches =
        _constantTimeEquals(candidateHash, match.passwordHash);

    if (!idMatches || !passwordMatches) {
      final lockoutSecs = await _recordTeacherFailedAttempt();
      if (lockoutSecs > 0) {
        throw AuthException(
          'Account temporarily locked after $maxTeacherAttempts failed attempts. Try again in ${lockoutSecs}s.',
        );
      }
      throw const AuthException(
        'Invalid faculty email, Faculty ID, or password.',
      );
    }

    await _clearTeacherLockout();
    await _storage.setString(AppConstants.currentStudentIdKey, match.id);
    return match;
  }

  Future<int> _recordTeacherFailedAttempt() async {
    var attempts = 0;
    final raw = _storage.getString(AppConstants.teacherLockoutKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        attempts = (decoded['attempts'] as int?) ?? 0;
      } on FormatException {
        attempts = 0;
      }
    }

    attempts++;
    String? lockedUntil;
    var lockSeconds = 0;
    if (attempts >= maxTeacherAttempts) {
      final until = DateTime.now().add(teacherLockoutDuration);
      lockedUntil = until.toIso8601String();
      lockSeconds = teacherLockoutDuration.inSeconds;
      attempts = 0;
    }

    await _storage.setString(
      AppConstants.teacherLockoutKey,
      jsonEncode({
        'attempts': attempts,
        'lockedUntil': lockedUntil,
      }),
    );
    return lockSeconds;
  }

  Future<void> _clearTeacherLockout() async {
    await _storage.remove(AppConstants.teacherLockoutKey);
  }

  Future<StudentUser> updateProfile({
    required String userId,
    required String fullName,
    required String department,
    required String yearLevel,
    required String studentId,
    required String phoneNumber,
    required String university,
    required String bio,
    required List<String> interests,
    String? photoBase64,
    bool updatePhoto = false,
  }) async {
    final users = _loadUsers();
    final index = users.indexWhere((u) => u.id == userId);
    if (index == -1) {
      throw const AuthException('Account not found. Please sign in again.');
    }

    final existing = users[index];
    final updated = existing.copyWith(
      fullName: fullName.trim(),
      department: department.trim(),
      yearLevel: yearLevel.trim(),
      studentId: studentId.trim(),
      phoneNumber: phoneNumber.trim(),
      university: university.trim(),
      bio: bio.trim(),
      interests: interests,
      photoBase64: updatePhoto ? photoBase64 : null,
      clearPhoto: updatePhoto && (photoBase64 == null || photoBase64.isEmpty),
    );

    users[index] = updated;
    await _saveUsers(users);
    return updated;
  }

  Future<StudentUser> updatePhoto({
    required String userId,
    required String? photoBase64,
  }) async {
    final users = _loadUsers();
    final index = users.indexWhere((u) => u.id == userId);
    if (index == -1) {
      throw const AuthException('Account not found. Please sign in again.');
    }

    final updated = users[index].copyWith(
      photoBase64: photoBase64,
      clearPhoto: photoBase64 == null || photoBase64.isEmpty,
    );

    users[index] = updated;
    await _saveUsers(users);
    return updated;
  }

  Future<StudentUser> updateSubjects({
    required String userId,
    required List<String> subjectIds,
  }) async {
    final users = _loadUsers();
    final index = users.indexWhere((u) => u.id == userId);
    if (index == -1) {
      throw const AuthException('Account not found. Please sign in again.');
    }

    final updated = users[index].copyWith(
      selectedSubjects: List<String>.unmodifiable(subjectIds),
    );

    users[index] = updated;
    await _saveUsers(users);
    return updated;
  }

  Future<void> logout() async {
    await _storage.remove(AppConstants.currentStudentIdKey);
  }

  List<StudentUser> _loadUsers() {
    final raw = _storage.getString(AppConstants.registeredStudentsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(StudentUser.fromJson)
          .toList();
    } on FormatException {
      return [];
    }
  }

  Future<void> _saveUsers(List<StudentUser> users) async {
    final encoded = jsonEncode(users.map((u) => u.toJson()).toList());
    await _storage.setString(AppConstants.registeredStudentsKey, encoded);
  }

  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _generateId() {
    final random = Random.secure();
    final bytes = List<int>.generate(12, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  /// Key-stretched salted SHA-256 digest used for teacher accounts.
  String _hashPasswordStretched(String password, String salt) {
    List<int> digest = utf8.encode('$salt:$password');
    for (var i = 0; i < 1000; i++) {
      digest = sha256.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return AuthRepository(storage);
});
