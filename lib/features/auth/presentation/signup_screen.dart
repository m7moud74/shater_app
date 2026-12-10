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

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  static final _passwordPattern = RegExp(
    r'^(?=.*?[A-Z])(?=.*?[a-z])(?=.*?[0-9])(?=.*?[#?!@$ %^&*-]).{8,}$',
  );

  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _loading = false;
  String? _errorMessage;
  String? _emailServerError;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    if (_emailServerError != null) return _emailServerError;
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';
    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(email)) return 'Enter a valid email address';
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _emailServerError = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _loading = true);
    try {
      await context.read<AuthController>().register(
        firstName: _firstName.text,
        lastName: _lastName.text,
        email: _email.text,
        password: _password.text,
        confirmPassword: _confirmPassword.text,
      );
      if (!mounted) return;
      final email = Uri.encodeComponent(_email.text.trim());
      showSuccessSnackBar(context, 'Account created. Check your inbox.');
      context.go('/verify-email?email=$email');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'Auth.DuplicateEmail') {
        setState(() => _emailServerError = 'This email is already registered.');
        _formKey.currentState?.validate();
      } else {
        setState(() => _errorMessage = error.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      side: const RafiqBubble(
        message: "Hi! I'm Rafiq. Ready to code?",
        typewriter: true,
        imageWidth: 190,
      ),
      child: Form(
        key: _formKey,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Already have an account? ',
                      style: TextStyle(color: AppColors.slate, fontSize: 13),
                    ),
                    TextButton(
                      onPressed: () => context.go('/login'),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Log in'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Start your coding journey!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 29,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 30),
              AppTextField(
                label: 'First Name',
                controller: _firstName,
                hint: 'e.g Mahmoud',
                icon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'First name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Last Name',
                controller: _lastName,
                hint: 'e.g Diab',
                icon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.familyName],
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Last name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Email',
                controller: _email,
                hint: 'e.g Mahmoud@gmail.com',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: _validateEmail,
                onChanged: (_) {
                  if (_emailServerError != null) {
                    setState(() => _emailServerError = null);
                  }
                },
              ),
              const SizedBox(height: 16),
              AppPasswordField(
                label: 'Password',
                controller: _password,
                hint: 'At least 8 characters',
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) {
                  final password = value ?? '';
                  if (password.isEmpty) return 'Password is required';
                  if (!_passwordPattern.hasMatch(password)) {
                    return 'Use 8+ characters with uppercase, lowercase, a number and a symbol.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppPasswordField(
                label: 'Confirm Password',
                controller: _confirmPassword,
                hint: 'Re-enter your password',
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onFieldSubmitted: (_) => _submit(),
                validator: (value) {
                  if ((value ?? '').isEmpty) {
                    return 'Confirm your password';
                  }
                  if (value != _password.text) {
                    return "Passwords don't match";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _TermsRow(
                value: _acceptedTerms,
                onChanged: (value) => setState(() {
                  _acceptedTerms = value;
                  if (value) {
                    _showTermsError = false;
                    _errorMessage = null;
                  }
                }),
                onPrivacy: () => context.push('/privacy-policy'),
                onTerms: () => context.push('/terms-of-service'),
              ),
              if (_showTermsError && !_acceptedTerms) ...[
                const SizedBox(height: 4),
                const Text(
                  'You must accept the terms to continue.',
                  style: TextStyle(color: AppColors.danger, fontSize: 12.5),
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                InlineError(message: _errorMessage!),
              ],
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Sign Up',
                loading: _loading,
                onPressed: () {
                  if (!_acceptedTerms) {
                    setState(() => _showTermsError = true);
                    return;
                  }
                  _submit();
                },
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Already learning with us? ',
                    style: TextStyle(color: AppColors.slate, fontSize: 12.5),
                  ),
                  TextButton(
                    onPressed: () => context.go('/login'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Log in to your account',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TermsRow extends StatelessWidget {
  const _TermsRow({
    required this.value,
    required this.onChanged,
    required this.onPrivacy,
    required this.onTerms,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback onPrivacy;
  final VoidCallback onTerms;

  @override
  Widget build(BuildContext context) {
    const linkStyle = TextStyle(
      color: AppColors.blue,
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    );
    const textStyle = TextStyle(color: AppColors.slate, fontSize: 12.5);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          height: 28,
          child: Checkbox(
            value: value,
            onChanged: (checked) => onChanged(checked ?? false),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text("I agree to Shater's ", style: textStyle),
              InkWell(
                onTap: onTerms,
                child: const Text('Terms of Service', style: linkStyle),
              ),
              const Text(' and ', style: textStyle),
              InkWell(
                onTap: onPrivacy,
                child: const Text('Privacy Policy', style: linkStyle),
              ),
              const Text('.', style: textStyle),
            ],
          ),
        ),
      ],
    );
  }
}
