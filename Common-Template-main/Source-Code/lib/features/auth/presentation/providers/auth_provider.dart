import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/auth/domain/models/student_user.dart';

/// Immutable state exposed by [AuthNotifier].
class AuthState {
  const AuthState({
    this.currentUser,
    this.isLoading = false,
    this.errorMessage,
  });

  final StudentUser? currentUser;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => currentUser != null;

  AuthState copyWith({
    StudentUser? currentUser,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      currentUser: clearUser ? null : (currentUser ?? this.currentUser),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Manages student session state across the app.
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final repository = ref.watch(authRepositoryProvider);
    final savedUser = repository.getCurrentUser();
    return AuthState(currentUser: savedUser);
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String department,
    required String yearLevel,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await ref.read(authRepositoryProvider).register(
            fullName: fullName,
            email: email,
            department: department,
            yearLevel: yearLevel,
            password: password,
          );
      state = AuthState(currentUser: user);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await ref.read(authRepositoryProvider).login(
            email: email,
            password: password,
          );
      state = AuthState(currentUser: user);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> registerTeacher({
    required String fullName,
    required String email,
    required String employeeId,
    required String department,
    required String specialization,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final teacher = await ref.read(authRepositoryProvider).registerTeacher(
            fullName: fullName,
            email: email,
            employeeId: employeeId,
            department: department,
            specialization: specialization,
            password: password,
          );
      state = AuthState(currentUser: teacher);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> loginTeacher({
    required String email,
    required String employeeId,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final teacher = await ref.read(authRepositoryProvider).loginTeacher(
            email: email,
            employeeId: employeeId,
            password: password,
          );
      state = AuthState(currentUser: teacher);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  int teacherLockoutRemainingSeconds() {
    return ref.read(authRepositoryProvider).getTeacherLockoutRemainingSeconds();
  }

  Future<bool> updateProfile({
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
    final current = state.currentUser;
    if (current == null) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await ref.read(authRepositoryProvider).updateProfile(
            userId: current.id,
            fullName: fullName,
            department: department,
            yearLevel: yearLevel,
            studentId: studentId,
            phoneNumber: phoneNumber,
            university: university,
            bio: bio,
            interests: interests,
            photoBase64: photoBase64,
            updatePhoto: updatePhoto,
          );
      state = AuthState(currentUser: updated);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> updatePhoto(String? photoBase64) async {
    final current = state.currentUser;
    if (current == null) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await ref.read(authRepositoryProvider).updatePhoto(
            userId: current.id,
            photoBase64: photoBase64,
          );
      state = AuthState(currentUser: updated);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> updateSubjects(List<String> subjectIds) async {
    final current = state.currentUser;
    if (current == null) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await ref.read(authRepositoryProvider).updateSubjects(
            userId: current.id,
            subjectIds: subjectIds,
          );
      state = AuthState(currentUser: updated);
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, clearError: true);
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState();
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
