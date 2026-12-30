import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/utils/form_validators.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/core/widgets/study_circle_logo.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/auth/presentation/widgets/auth_scaffold.dart';

enum _TeacherAuthMode { signIn, register }

/// Dedicated, secure login & faculty registration portal for teachers.
///
/// Enforces Faculty/Employee ID verification, key-stretched salted SHA-256
/// hashing, constant-time comparison, and temporary brute-force lockout.
class TeacherLoginScreen extends ConsumerStatefulWidget {
  const TeacherLoginScreen({super.key});

  @override
  ConsumerState<TeacherLoginScreen> createState() => _TeacherLoginScreenState();
}

class _TeacherLoginScreenState extends ConsumerState<TeacherLoginScreen> {
  final _signInKey = GlobalKey<FormState>();
  final _registerKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _employeeIdController = TextEditingController();
  final _specializationController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  _TeacherAuthMode _mode = _TeacherAuthMode.signIn;
  String? _selectedDepartment;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  double _passwordStrength = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _employeeIdController.dispose();
    _specializationController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateFacultyEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your faculty email';
    }
    return FormValidators.email(trimmed);
  }

  String? _validateEmployeeId(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your Faculty ID';
    }
    if (!RegExp(r'^[a-zA-Z0-9\-_]{3,20}$').hasMatch(trimmed)) {
      return 'Use 3-20 letters, numbers, or hyphens';
    }
    return null;
  }

  Future<void> _submitSignIn() async {
    ref.read(authProvider.notifier).clearError();
    if (!_signInKey.currentState!.validate()) return;

    final success = await ref.read(authProvider.notifier).loginTeacher(
          email: _emailController.text,
          employeeId: _employeeIdController.text,
          password: _passwordController.text,
        );

    if (success && mounted) {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _submitRegister() async {
    ref.read(authProvider.notifier).clearError();
    if (!_registerKey.currentState!.validate()) return;

    final success = await ref.read(authProvider.notifier).registerTeacher(
          fullName: _nameController.text,
          email: _emailController.text,
          employeeId: _employeeIdController.text,
          department: _selectedDepartment!,
          specialization: _specializationController.text,
          password: _passwordController.text,
        );

    if (success && mounted) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final lockoutSeconds =
        ref.read(authProvider.notifier).teacherLockoutRemainingSeconds();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final headerGradient = isDark
        ? const [
            Color(0xFF0F172A),
            Color(0xFF1E293B),
            Color(0xFF065F46),
          ]
        : const [
            Color(0xFF0F172A),
            Color(0xFF1E3A8A),
            Color(0xFF0F766E),
          ];

    return Scaffold(
      body: Stack(
        children: [
          Container(
            height: 256,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: headerGradient,
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(32),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingMd,
                  vertical: AppConstants.spacingLg,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const StudyCircleLogo(size: 68),
                      const SizedBox(height: AppConstants.spacingSm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.verified_user_rounded,
                              size: 14,
                              color: Color(0xFF6EE7B7),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'SECURE FACULTY PORTAL',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      Text(
                        _mode == _TeacherAuthMode.signIn
                            ? 'Teacher Login'
                            : 'Faculty Registration',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Verified access with Faculty ID & encrypted password',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.84),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppConstants.spacingLg),
                      SectionCard(
                        padding: const EdgeInsets.all(AppConstants.spacingLg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Sign In vs Register toggle.
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<_TeacherAuthMode>(
                                segments: const [
                                  ButtonSegment(
                                    value: _TeacherAuthMode.signIn,
                                    label: Text('Sign In'),
                                  ),
                                  ButtonSegment(
                                    value: _TeacherAuthMode.register,
                                    label: Text('Register'),
                                  ),
                                ],
                                selected: {_mode},
                                onSelectionChanged: authState.isLoading
                                    ? null
                                    : (selection) {
                                        ref
                                            .read(authProvider.notifier)
                                            .clearError();
                                        setState(() => _mode = selection.first);
                                      },
                              ),
                            ),
                            const SizedBox(height: AppConstants.spacingMd),
                            if (lockoutSeconds > 0) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppConstants.radiusMd,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.lock_clock_rounded,
                                      size: 20,
                                      color: colorScheme.onErrorContainer,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Security lockout active. Please wait ${lockoutSeconds}s before trying again.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: colorScheme.onErrorContainer,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppConstants.spacingMd),
                            ] else if (authState.errorMessage != null) ...[
                              AuthErrorBanner(message: authState.errorMessage!),
                              const SizedBox(height: AppConstants.spacingMd),
                            ],
                            if (_mode == _TeacherAuthMode.signIn)
                              _buildSignInForm(authState, theme)
                            else
                              _buildRegisterForm(authState, theme),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      // Switch back to Student Login.
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Are you a student?',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: authState.isLoading
                                ? null
                                : () {
                                    ref
                                        .read(authProvider.notifier)
                                        .clearError();
                                    context.go(AppRoutes.login);
                                  },
                            icon: const Icon(Icons.school_outlined, size: 17),
                            label: const Text('Student Login'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignInForm(AuthState authState, ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Form(
      key: _signInKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _emailController,
            enabled: !authState.isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Faculty Email',
              hintText: 'name@university.edu',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: _validateFacultyEmail,
            onChanged: (_) => ref.read(authProvider.notifier).clearError(),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          TextFormField(
            controller: _employeeIdController,
            enabled: !authState.isLoading,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Faculty / Employee ID',
              hintText: 'e.g. FAC-2026',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            validator: _validateEmployeeId,
            onChanged: (_) => ref.read(authProvider.notifier).clearError(),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          TextFormField(
            controller: _passwordController,
            enabled: !authState.isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: FormValidators.loginPassword,
            onChanged: (_) => ref.read(authProvider.notifier).clearError(),
            onFieldSubmitted: (_) => _submitSignIn(),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          FilledButton.icon(
            onPressed: authState.isLoading ? null : _submitSignIn,
            icon: authState.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.shield_rounded, size: 18),
            label: const Text('Secure Sign In'),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Row(
            children: [
              Icon(
                Icons.security_rounded,
                size: 14,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Protected by salted key-stretched hashing & lockout defense.',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm(AuthState authState, ThemeData theme) {
    final (strengthLabel, strengthColor) = switch (_passwordStrength) {
      < 0.4 => ('Weak', const Color(0xFFDC2626)),
      < 0.7 => ('Fair', const Color(0xFFD97706)),
      < 0.9 => ('Good', const Color(0xFF4F46E5)),
      _ => ('Strong', const Color(0xFF0D9488)),
    };

    return Form(
      key: _registerKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _nameController,
            enabled: !authState.isLoading,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              hintText: 'e.g. Dr. Meera Nair',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: FormValidators.fullName,
          ),
          const SizedBox(height: AppConstants.spacingMd),
          TextFormField(
            controller: _emailController,
            enabled: !authState.isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Faculty Email',
              hintText: 'name@university.edu',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: _validateFacultyEmail,
          ),
          const SizedBox(height: AppConstants.spacingMd),
          TextFormField(
            controller: _employeeIdController,
            enabled: !authState.isLoading,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Faculty / Employee ID',
              hintText: 'e.g. FAC-2026',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            validator: _validateEmployeeId,
          ),
          const SizedBox(height: AppConstants.spacingMd),
          DropdownButtonFormField<String>(
            initialValue: _selectedDepartment,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Department',
              prefixIcon: Icon(Icons.school_outlined),
            ),
            items: [
              for (final dept in AppConstants.departments)
                DropdownMenuItem(value: dept, child: Text(dept)),
            ],
            onChanged: authState.isLoading
                ? null
                : (value) => setState(() => _selectedDepartment = value),
            validator: (value) =>
                FormValidators.requiredSelection(value, 'department'),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          TextFormField(
            controller: _specializationController,
            enabled: !authState.isLoading,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Specialization / Subject Area',
              hintText: 'e.g. Algorithms & Systems',
              prefixIcon: Icon(Icons.auto_stories_outlined),
            ),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) return 'Please enter your specialization';
              return null;
            },
          ),
          const SizedBox(height: AppConstants.spacingMd),
          TextFormField(
            controller: _passwordController,
            enabled: !authState.isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: FormValidators.strongPassword,
            onChanged: (value) {
              setState(() {
                _passwordStrength = FormValidators.passwordStrength(value);
              });
            },
          ),
          if (_passwordController.text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: _passwordStrength,
                      minHeight: 6,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(strengthColor),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  strengthLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: strengthColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppConstants.spacingMd),
          TextFormField(
            controller: _confirmPasswordController,
            enabled: !authState.isLoading,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Confirm Password',
              prefixIcon: const Icon(Icons.verified_user_outlined),
              suffixIcon: IconButton(
                tooltip: _obscureConfirm ? 'Show password' : 'Hide password',
                onPressed: () {
                  setState(() => _obscureConfirm = !_obscureConfirm);
                },
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) => FormValidators.confirmPassword(
              value,
              _passwordController.text,
            ),
            onFieldSubmitted: (_) => _submitRegister(),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          FilledButton.icon(
            onPressed: authState.isLoading ? null : _submitRegister,
            icon: authState.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.verified_user_rounded, size: 18),
            label: const Text('Create Faculty Account'),
          ),
        ],
      ),
    );
  }
}
