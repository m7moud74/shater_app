import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/widgets/auth_scaffold.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/rafiq_bubble.dart';
import '../state/auth_controller.dart';
import '../widgets/otp_input.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  late final String _email;
  String _otp = '';
  bool _loading = false;
  bool _resending = false;
  String? _errorMessage;
  String _rafiqMessage = 'Just sent you a code to your inbox.';
  int _resendSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _email = (widget.initialEmail ?? context.read<AuthController>().email ?? '')
        .trim();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown([int seconds = 30]) {
    _timer?.cancel();
    setState(() => _resendSeconds = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _verify() async {
    if (_otp.length != 6 || _loading) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
      _rafiqMessage = 'Checking your magic code...';
    });

    try {
      await context.read<AuthController>().verifyEmail(
        email: _email,
        otp: _otp,
      );
      if (!mounted) return;
      context.go('/parental-consent');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'Auth.AlreadyVerified') {
        showInfoSnackBar(
          context,
          'This email is already verified. Please log in.',
        );
        context.go('/login?email=${Uri.encodeComponent(_email)}');
        return;
      }
      setState(() {
        _errorMessage = error.code == 'Auth.ExpiredVerificationCode'
            ? 'That code has expired. Request a new one.'
            : error.message;
        _rafiqMessage = "Oops! That code didn't match. Try again!";
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    if (_resendSeconds > 0 || _resending) return;
    setState(() => _resending = true);
    try {
      await context.read<AuthController>().resendVerification(_email);
      if (!mounted) return;
      _startCountdown();
      setState(() => _rafiqMessage = 'Sent a fresh code! Check your inbox.');
      showSuccessSnackBar(context, 'A new code is on its way.');
    } on ApiException catch (error) {
      if (!mounted) return;
      showInfoSnackBar(
        context,
        error.statusCode == 404
            ? 'Resending is not available yet. Please contact support.'
            : error.message,
      );
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      side: RafiqBubble(message: _rafiqMessage, imageWidth: 180),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: _email.isEmpty
            ? _MissingEmail(onSignup: () => context.go('/signup'))
            : _buildForm(),
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.softBlue,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.mark_email_unread_outlined,
            color: AppColors.blueDeep,
            size: 30,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Please check your email',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              "We've sent a 6-digit code to ",
              style: TextStyle(color: AppColors.muted, fontSize: 14),
            ),
            Text(
              _email,
              style: const TextStyle(
                color: AppColors.blueDeep,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        OtpInput(
          onChanged: (value) {
            setState(() {
              _otp = value;
              if (_errorMessage != null) {
                _errorMessage = null;
                _rafiqMessage = 'Just sent you a code to your inbox.';
              }
            });
          },
          onCompleted: (_) => _verify(),
          hasError: _errorMessage != null,
          enabled: !_loading,
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.danger,
                size: 18,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 26),
        PrimaryButton(
          label: 'Verify',
          loading: _loading,
          onPressed: _otp.length == 6 ? _verify : null,
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              "Didn't receive an email? ",
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            if (_resendSeconds > 0)
              Text(
                'Resend in ${_resendSeconds}s',
                style: const TextStyle(
                  color: AppColors.faint,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              TextButton(
                onPressed: _resending ? null : _resend,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  _resending ? 'Sending...' : 'Resend',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => context.go('/signup'),
          child: const Text(
            'Wrong email address? Start over',
            style: TextStyle(fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

class _MissingEmail extends StatelessWidget {
  const _MissingEmail({required this.onSignup});

  final VoidCallback onSignup;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.alternate_email_rounded,
          color: AppColors.blueDeep,
          size: 46,
        ),
        const SizedBox(height: 16),
        const Text(
          'We need your email',
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Register again so we can send you a fresh verification code.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 14),
        ),
        const SizedBox(height: 24),
        PrimaryButton(label: 'Go to sign up', onPressed: onSignup),
      ],
    );
  }
}
