// Login view that authenticates users and links to registration.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:socialu/providers/auth_provider.dart';
import 'package:socialu/router/app_routes.dart';
import 'package:socialu/theme/app_theme.dart';

/// Authenticates existing users and links to account registration.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

/// Maintains credential input, validation errors, and sign-in navigation.
class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Sends validated credentials and surfaces backend authentication errors.
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    // Stop before calling the backend if local form validation fails.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _errorMessage = null;
    });

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.login(
      _usernameController.text.trim(),
      _passwordController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      // Successful login moves into the authenticated tab shell.
      context.go(AppRoutes.home);
      return;
    }

    // Keep the inline field error and optional snackbar in sync.
    final message = authProvider.errorMessage ?? 'Wrong username or password.';

    // 400/401 errors should be visible immediately as snackbars.
    if (authProvider.hasClientAuthError) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }

    setState(() {
      _errorMessage = message;
    });
  }

  /// Renders the branded heading with the active theme colors.
  Widget _buildTitle(ThemeData theme) {
    return Text(
      'Welcome to SocialU',
      style: theme.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.onSurface,
      ),
    );
  }

  /// Builds username input and its required-value validation.
  Widget _buildUsernameField() {
    return _LoginTextField(
      controller: _usernameController,
      label: 'Username',
      icon: Icons.person_rounded,
      textInputAction: TextInputAction.next,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter your username.';
        }

        return null;
      },
    );
  }

  /// Builds obscured password input and submission behavior.
  Widget _buildPasswordField(bool isLoading) {
    return _LoginTextField(
      controller: _passwordController,
      label: 'Password',
      icon: Icons.lock_rounded,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => isLoading ? null : _submit(),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter your password.';
        }

        return null;
      },
      suffixIcon: IconButton(
        tooltip: _obscurePassword ? 'Show password' : 'Hide password',
        onPressed: () {
          setState(() {
            _obscurePassword = !_obscurePassword;
          });
        },
        icon: Icon(
          _obscurePassword
              ? Icons.visibility_rounded
              : Icons.visibility_off_rounded,
        ),
      ),
    );
  }

  /// Reserves stable space while animating any authentication error.
  Widget _buildErrorMessage() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: _errorMessage == null
          ? const SizedBox(height: 24)
          : Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Color(0xFFFF9E9E), fontSize: 14),
              ),
            ),
    );
  }

  /// Builds the primary login action with progress feedback.
  Widget _buildLoginButton(ThemeData theme, bool isLoading) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: isLoading ? null : _submit,
        style: FilledButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          disabledBackgroundColor: context.appSurfaceAlt,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : const Text(
                'Log in',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }

  /// Builds navigation to the account-creation form.
  Widget _buildRegisterButton(ThemeData theme, bool isLoading) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: isLoading
            ? null
            : () {
                context.push(AppRoutes.register);
              },
        style: FilledButton.styleFrom(
          backgroundColor: theme.colorScheme.secondary,
          foregroundColor: theme.colorScheme.onSecondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        child: const Text(
          'Register',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;
    // Login participates in the same app-wide color mode as authenticated views.
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 28),
                    _buildTitle(theme),
                    const SizedBox(height: 32),
                    _buildUsernameField(),
                    const SizedBox(height: 16),
                    _buildPasswordField(isLoading),
                    _buildErrorMessage(),
                    const SizedBox(height: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildLoginButton(theme, isLoading),
                        const SizedBox(height: 12),
                        _buildRegisterButton(theme, isLoading),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared styled form field for the two login credentials.
class _LoginTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscureText;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final String? Function(String?) validator;
  final Widget? suffixIcon;

  const _LoginTextField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.validator,
    this.obscureText = false,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      validator: validator,
      style: TextStyle(color: colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffixIcon,
        errorMaxLines: 2,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.appStrongBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.4),
        ),
      ),
    );
  }
}
