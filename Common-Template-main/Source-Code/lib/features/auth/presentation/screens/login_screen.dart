import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/utils/form_validators.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/auth/presentation/widgets/auth_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    ref.read(authProvider.notifier).clearError();
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(authProvider.notifier).login(
          email: _emailController.text,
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
      title: 'Welcome Back',
      subtitle: 'Sign in to continue to ${AppConstants.appName}',
      footer: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'New to ${AppConstants.appName}?',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              TextButton(
                onPressed: authState.isLoading
                    ? null
                    : () {
                        ref.read(authProvider.notifier).clearError();
                        context.go(AppRoutes.register);
                      },
                child: const Text('Create Account'),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: authState.isLoading
                ? null
                : () {
                    ref.read(authProvider.notifier).clearError();
                    context.go(AppRoutes.teacherLogin);
                  },
            icon: const Icon(Icons.verified_user_outlined, size: 17),
            label: const Text('Teacher / Faculty Login'),
          ),
          const SizedBox(height: 2),
          Text(
            'Accounts are stored securely on this device.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      child: AutofillGroup(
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
                controller: _emailController,
                enabled: !authState.isLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Student Email',
                  hintText: 'you@university.edu',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: FormValidators.email,
                onChanged: (_) => ref.read(authProvider.notifier).clearError(),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              TextFormField(
                controller: _passwordController,
                enabled: !authState.isLoading,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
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
                validator: FormValidators.loginPassword,
                onChanged: (_) => ref.read(authProvider.notifier).clearError(),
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
                    : const Text('Sign In'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
