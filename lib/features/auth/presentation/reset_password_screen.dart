import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/auth_scaffold.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/rafiq_bubble.dart';
import '../state/auth_controller.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, this.initialEmail, this.initialToken});

  final String? initialEmail;
  final String? initialToken;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  static final _passwordPattern = RegExp(
    r'^(?=.*?[A-Z])(?=.*?[a-z])(?=.*?[0-9])(?=.*?[#?!@$ %^&*-]).{8,}$',
  );

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late final TextEditingController _tokenController;
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _loading = false;
  bool _done = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
    _tokenController = TextEditingController(text: widget.initialToken ?? '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';
    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(email)) return 'Enter a valid email address';
    return null;
  }

  /// Accepts either a bare token or a full reset link and returns the token.
  static String _normalizeToken(String raw) {
    final value = raw.trim();
    if (!value.contains('token=')) return value;

    final fromQuery = Uri.tryParse(value)?.queryParameters['token'];
    if (fromQuery != null && fromQuery.isNotEmpty) return fromQuery.trim();

    final match = RegExp(r'token=([^&\s]+)').firstMatch(value);
    if (match == null) return value;
    return Uri.decodeComponent(match.group(1)!).trim();
  }

  int get _passwordScore {
    final password = _passwordController.text;
    if (password.isEmpty) return 0;
    var score = 0;
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password)) {
      score++;
    }
    if (RegExp(r'\d').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;
    return score.clamp(0, 4);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _loading = true);
    try {
      await context.read<AuthController>().resetPassword(
        email: _emailController.text,
        token: _normalizeToken(_tokenController.text),
        newPassword: _passwordController.text,
      );
      if (!mounted) return;
      setState(() => _done = true);
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'Auth.InvalidPasswordResetToken' =>
          'This reset link is invalid or has expired. Request a new one.',
        'Auth.PasswordResetFailed' =>
          'Password reset failed. Use 8+ characters with uppercase, lowercase, '
              'a number and a symbol.',
        _ => error.message,
      };
      setState(() => _errorMessage = message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      side: const RafiqBubble(
        message: 'Almost there! Choose a strong new password.',
        imageWidth: 185,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: _done ? _buildDone() : _buildForm(),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.password_rounded,
            color: AppColors.blueDeep,
            size: 44,
          ),
          const SizedBox(height: 16),
          const Text(
            'Choose a new password',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 27,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Paste the reset link from your email — or just the token inside '
            'it — and choose a new password.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 26),
          AppTextField(
            label: 'Email',
            controller: _emailController,
            hint: 'e.g Mahmoud@gmail.com',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            validator: _validateEmail,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Reset token or link',
            controller: _tokenController,
            hint: 'Paste the full link or just the token',
            icon: Icons.key_outlined,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
            validator: (value) {
              if (_normalizeToken(value ?? '').isEmpty) {
                return 'Reset token is required';
              }
              return null;
            },
          ),
          if (_normalizeToken(_tokenController.text) !=
              _tokenController.text.trim()) ...[
            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(Icons.link_rounded, size: 15, color: AppColors.blueDeep),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Reset link detected — we will use the token inside it.',
                    style: TextStyle(color: AppColors.blueDeep, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          AppPasswordField(
            label: 'New password',
            controller: _passwordController,
            hint: 'At least 8 characters',
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: (_) => setState(() {}),
            validator: (value) {
              final password = value ?? '';
              if (password.isEmpty) return 'New password is required';
              if (!_passwordPattern.hasMatch(password)) {
                return 'Use 8+ characters with uppercase, lowercase, a number and a symbol.';
              }
              return null;
            },
          ),
          if (_passwordController.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            _PasswordStrength(score: _passwordScore),
          ],
          const SizedBox(height: 16),
          AppPasswordField(
            label: 'Confirm new password',
            controller: _confirmController,
            hint: 'Re-enter the new password',
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onFieldSubmitted: (_) => _submit(),
            validator: (value) {
              if ((value ?? '').isEmpty) return 'Confirm your new password';
              if (value != _passwordController.text) {
                return "Passwords don't match";
              }
              return null;
            },
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            InlineError(message: _errorMessage!),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Reset password',
            loading: _loading,
            onPressed: _submit,
          ),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () => context.go('/forgot-password'),
            child: const Text('Request a new link'),
          ),
        ],
      ),
    );
  }

  Widget _buildDone() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: const BoxDecoration(
            color: Color(0xFFE9FBF0),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.check_rounded,
            color: AppColors.success,
            size: 34,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Password updated',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 27,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'You can now log in to ${_emailController.text.trim()} with your new '
          'password. For your security, all other sessions were signed out.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 14,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 26),
        PrimaryButton(
          label: 'Go to login',
          onPressed: () {
            final email = Uri.encodeComponent(_emailController.text.trim());
            context.go('/login?email=$email');
          },
        ),
      ],
    );
  }
}

class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength({required this.score});

  final int score;

  static const _labels = ['Too weak', 'Weak', 'Fair', 'Strong', 'Excellent'];
  static const _colors = [
    AppColors.danger,
    Color(0xFFEA580C),
    Color(0xFFCA8A04),
    Color(0xFF16A34A),
    Color(0xFF15803D),
  ];

  @override
  Widget build(BuildContext context) {
    final index = score.clamp(0, 4);
    final color = _colors[index];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < index ? color : AppColors.borderSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              if (i != 3) const SizedBox(width: 5),
            ],
          ],
        ),
        const SizedBox(height: 5),
        Text(
          'Strength: ${_labels[index]}',
          style: TextStyle(
            color: color,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
