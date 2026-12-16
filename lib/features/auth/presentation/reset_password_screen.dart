import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/auth_scaffold.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/rafiq_bubble.dart';
import '../state/auth_bloc.dart';
import '../widgets/otp_input.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, this.initialEmail, this.initialCode});

  final String? initialEmail;

  /// Accepted for deep-link compatibility; the user can still enter/edit code.
  final String? initialCode;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  static final _passwordPattern = RegExp(
    r'^(?=.*?[A-Z])(?=.*?[a-z])(?=.*?[0-9])(?=.*?[#?!@$ %^&*-]).{8,}$',
  );

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  late String _otp;
  bool _loading = false;
  bool _done = false;
  String? _errorMessage;

  /// Single-use token returned by `verify-password-reset-otp`.
  ///
  /// It is kept between attempts so a failed password policy check does not
  /// consume the OTP and force the parent to request a new code.
  String? _resetSessionToken;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
    final digits = (widget.initialCode ?? '').replaceAll(RegExp(r'\D'), '');
    _otp = digits.length > 6 ? digits.substring(0, 6) : digits;
  }

  @override
  void dispose() {
    _emailController.dispose();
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
    if (_otp.length != 6) {
      setState(() => _errorMessage = 'Enter the 6-digit reset code.');
      return;
    }

    final bloc = context.read<AuthBloc>();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() => _loading = true);
    try {
      var token = _resetSessionToken;
      if (token == null || token.isEmpty) {
        token = await bloc.verifyPasswordResetOtp(email: email, otp: _otp);
        _resetSessionToken = token;
      }

      await bloc.resetPassword(
        email: email,
        resetSessionToken: token,
        newPassword: password,
        confirmPassword: _confirmController.text,
      );
      if (!mounted) return;
      setState(() {
        _resetSessionToken = null;
        _done = true;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'Auth.InvalidPasswordResetSession') {
        // The short-lived session expired; verify the code again on retry.
        _resetSessionToken = null;
      }
      setState(() => _errorMessage = _messageForError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _messageForError(ApiException error) {
    return switch (error.code) {
      'Auth.InvalidPasswordResetOtp' || 'Auth.ExpiredPasswordResetOtp' =>
        'This reset code is invalid or has expired. Request a new one.',
      'Auth.TooManyPasswordResetAttempts' =>
        'Too many invalid attempts. Request a new reset code.',
      'Auth.InvalidPasswordResetSession' =>
        'Your reset session expired. Request a new code and try again.',
      'Auth.PasswordResetCooldown' =>
        'Please wait a moment before requesting another reset code.',
      'Auth.PasswordResetFailed' =>
        'Password reset failed. Use 8+ characters with uppercase, lowercase, '
            'a number and a symbol.',
      _ => error.message,
    };
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      side: const RafiqBubble(
        message: 'Almost there! Enter your code and choose a new password.',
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
            'Enter the 6-digit code we sent to your email, then choose a new password.',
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
            onChanged: (_) {
              if (_resetSessionToken != null) {
                _resetSessionToken = null;
              }
            },
          ),
          const SizedBox(height: 18),
          const Text(
            'Reset code',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          OtpInput(
            initialValue: _otp,
            onChanged: (value) => setState(() {
              if (value != _otp) _resetSessionToken = null;
              _otp = value;
              if (_errorMessage != null) _errorMessage = null;
            }),
            hasError: _errorMessage != null && _otp.length != 6,
            enabled: !_loading,
          ),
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
            child: const Text('Request a new code'),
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
          'You can now log in to ${_emailController.text.trim()} with your new password. For your security, all other sessions were signed out.',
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
