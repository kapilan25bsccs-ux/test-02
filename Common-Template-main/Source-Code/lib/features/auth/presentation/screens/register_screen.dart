import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/app/theme/app_colors.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/utils/form_validators.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/auth/presentation/widgets/auth_scaffold.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  static const _departments = <String>[
    'Computer Science',
    'Data Science',
    'Mathematics',
    'Electronics & ECE',
    'Mechanical',
    'Civil',
    'Design',
    'Business',
    'Other',
  ];

  static const _yearLevels = <String>[
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year',
    'Graduate',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _selectedDepartment;
  String? _selectedYear;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  double _passwordStrength = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    ref.read(authProvider.notifier).clearError();
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(authProvider.notifier).register(
          fullName: _nameController.text,
          email: _emailController.text,
          department: _selectedDepartment!,
          yearLevel: _selectedYear!,
          password: _passwordController.text,
        );

    if (success && mounted) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AuthScaffold(
      title: 'Create Account',
      subtitle: 'Join ${AppConstants.appName} as a student',
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Already have an account?',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          TextButton(
            onPressed: authState.isLoading
                ? null
                : () {
                    ref.read(authProvider.notifier).clearError();
                    context.go(AppRoutes.login);
                  },
            child: const Text('Sign In'),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (authState.errorMessage != null) ...[
              AuthErrorBanner(message: authState.errorMessage!),
              const SizedBox(height: AppConstants.spacingMd),
            ],
            TextFormField(
              controller: _nameController,
              enabled: !authState.isLoading,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                hintText: 'e.g. Priya Sharma',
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
                labelText: 'Student Email',
                hintText: 'you@university.edu',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: FormValidators.email,
              onChanged: (_) => ref.read(authProvider.notifier).clearError(),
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
                for (final dept in _departments)
                  DropdownMenuItem(value: dept, child: Text(dept)),
              ],
              onChanged: authState.isLoading
                  ? null
                  : (value) => setState(() => _selectedDepartment = value),
              validator: (value) =>
                  FormValidators.requiredSelection(value, 'department'),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            DropdownButtonFormField<String>(
              initialValue: _selectedYear,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Year of Study',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
              items: [
                for (final year in _yearLevels)
                  DropdownMenuItem(value: year, child: Text(year)),
              ],
              onChanged: authState.isLoading
                  ? null
                  : (value) => setState(() => _selectedYear = value),
              validator: (value) =>
                  FormValidators.requiredSelection(value, 'year of study'),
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
                  tooltip:
                      _obscurePassword ? 'Show password' : 'Hide password',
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
              const SizedBox(height: AppConstants.spacingSm),
              _PasswordStrengthBar(strength: _passwordStrength),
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
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            FilledButton(
              onPressed: authState.isLoading ? null : _submit,
              child: authState.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : const Text('Create Account'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PasswordStrengthBar extends StatelessWidget {
  const _PasswordStrengthBar({required this.strength});

  final double strength;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (strength) {
      < 0.4 => ('Weak', const Color(0xFFDC2626)),
      < 0.7 => ('Fair', AppColors.amberAccent),
      < 0.9 => ('Good', AppColors.seed),
      _ => ('Strong', AppColors.tealAccent),
    };

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: strength,
              minHeight: 6,
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: AppConstants.spacingSm),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
