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

    if (match == null) {
      throw const AuthException('Invalid email or password.');
    }

    final candidateHash = _hashPassword(password, match.salt);
    if (!_constantTimeEquals(candidateHash, match.passwordHash)) {
      throw const AuthException('Invalid email or password.');
    }

    await _storage.setString(AppConstants.currentStudentIdKey, match.id);
    return match;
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
