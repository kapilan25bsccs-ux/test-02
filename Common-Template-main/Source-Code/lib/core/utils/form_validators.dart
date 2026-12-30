/// Reusable form validation rules for student authentication screens.
abstract final class FormValidators {
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _namePattern = RegExp(r"^[a-zA-Z][a-zA-Z\s'.-]*$");
  static final RegExp _upperPattern = RegExp(r'[A-Z]');
  static final RegExp _lowerPattern = RegExp(r'[a-z]');
  static final RegExp _digitPattern = RegExp(r'[0-9]');
  static final RegExp _phonePattern = RegExp(r'^[0-9+\-\s()]{7,20}$');
  static final RegExp _studentIdPattern = RegExp(r'^[a-zA-Z0-9\-_/]{3,24}$');

  static String? fullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your full name';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (!_namePattern.hasMatch(trimmed)) {
      return 'Please enter a valid name';
    }
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your student email';
    }
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  static String? requiredSelection(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return 'Please select your $label';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }

  static String? strongPassword(String? value) {
    final pwd = value ?? '';
    if (pwd.isEmpty) {
      return 'Please create a password';
    }
    if (pwd.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!_upperPattern.hasMatch(pwd)) {
      return 'Include at least one uppercase letter';
    }
    if (!_lowerPattern.hasMatch(pwd)) {
      return 'Include at least one lowercase letter';
    }
    if (!_digitPattern.hasMatch(pwd)) {
      return 'Include at least one number';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != original) {
      return 'Passwords do not match';
    }
    return null;
  }

  static String? optionalPhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!_phonePattern.hasMatch(trimmed)) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  static String? optionalStudentId(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!_studentIdPattern.hasMatch(trimmed)) {
      return 'Use 3-24 letters, numbers, or hyphens';
    }
    return null;
  }

  /// Computes a normalized password strength score from 0.0 to 1.0.
  static double passwordStrength(String password) {
    if (password.isEmpty) return 0;
    var score = 0;
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (_upperPattern.hasMatch(password) && _lowerPattern.hasMatch(password)) {
      score++;
    }
    if (_digitPattern.hasMatch(password)) score++;
    if (RegExp(r'[^a-zA-Z0-9]').hasMatch(password)) score++;
    return (score / 5).clamp(0.0, 1.0);
  }
}
