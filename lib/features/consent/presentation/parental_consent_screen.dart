import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/widgets/auth_scaffold.dart';
import '../../../core/widgets/primary_button.dart';
import '../../parent/domain/parent_models.dart';
import '../../parent/state/parent_bloc.dart';
import '../../parent/state/parent_state.dart';

class ParentalConsentScreen extends StatefulWidget {
  const ParentalConsentScreen({super.key});

  @override
  State<ParentalConsentScreen> createState() => _ParentalConsentScreenState();
}

class _ParentalConsentScreenState extends State<ParentalConsentScreen> {
  bool _guardianConfirmed = false;
  bool _dataConsented = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureLoaded());
  }

  Future<void> _ensureLoaded() async {
    final parent = context.read<ParentBloc>();
    if (parent.state.content == null && !parent.state.loading) {
      await parent.load();
    }
  }

  Future<void> _submit(ApprovalDecision decision) async {
    final parent = context.read<ParentBloc>();
    final content = parent.state.content;
    if (content == null) return;

    setState(() => _submitting = true);
    try {
      await parent.submitApproval(contentId: content.id, decision: decision);
      if (!mounted) return;

      if (decision == ApprovalDecision.approved) {
        showSuccessSnackBar(context, 'Consent saved. Welcome to Shater!');
      } else {
        showInfoSnackBar(
          context,
          'You can review this consent page again from the dashboard.',
        );
      }
      context.go('/dashboard');
    } on ApiException catch (error) {
      if (!mounted) return;
      showErrorSnackBar(context, error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ParentBloc, ParentState>(
      builder: (context, parent) {
        return AuthScaffold(
          centerVertically: false,
          side: _ConsentSidebar(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Parental Consent Required',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Before creating your child\'s learning profile, please review how '
                'Shater protects their privacy and grant parental permission.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 26),
              if (parent.loading && parent.content == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (parent.content == null)
                _LoadError(
                  message:
                      parent.error ?? 'The consent document is unavailable.',
                  onRetry: () => context.read<ParentBloc>().load(),
                )
              else
                ..._buildDocument(context, parent.content!),
              const SizedBox(height: 24),
              _ConsentCheckbox(
                value: _guardianConfirmed,
                onChanged: (value) =>
                    setState(() => _guardianConfirmed = value),
                richText: const TextSpan(
                  text:
                      "I confirm that I am the child's parent or legal guardian "
                      'and have the authority to create this account.',
                ),
              ),
              const SizedBox(height: 12),
              _ConsentCheckbox(
                value: _dataConsented,
                onChanged: (value) => setState(() => _dataConsented = value),
                richText: TextSpan(
                  children: [
                    const TextSpan(
                      text:
                          "I consent to the collection and use of my child's data "
                          'as described in the ',
                    ),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: InkWell(
                        onTap: () => context.push('/privacy-policy'),
                        child: const Text(
                          "Children's Privacy Policy",
                          style: TextStyle(
                            color: AppColors.blue,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                label: 'Agree & Continue',
                icon: Icons.arrow_forward_rounded,
                loading: _submitting,
                onPressed: (_guardianConfirmed && _dataConsented)
                    ? () => _submit(ApprovalDecision.approved)
                    : null,
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _submitting
                    ? null
                    : () => _submit(ApprovalDecision.rejected),
                child: const Text('I do not consent'),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => context.go('/dashboard'),
                child: const Text('Skip for now'),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildDocument(BuildContext context, ApprovalContent content) {
    // The backend document is rendered as cards. Icons cycle through the
    // three privacy themes used by the original design.
    const icons = [
      Icons.info_outline_rounded,
      Icons.tune_rounded,
      Icons.shield_outlined,
    ];

    final sections = content.sections;
    return [
      if (content.description.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Text(
            content.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.slate,
              fontSize: 13.5,
              height: 1.55,
            ),
          ),
        ),
      for (var index = 0; index < sections.length; index++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _ConsentCard(
            icon: icons[index % icons.length],
            title: sections[index].heading,
            description: sections[index].text,
          ),
        ),
      if (sections.isEmpty)
        _ConsentCard(
          icon: Icons.shield_outlined,
          title: content.title,
          description:
              'Shater only collects what is needed to run the learning '
              'experience. You can review, export or delete your child\'s data '
              'at any time.',
        ),
      const SizedBox(height: 8),
      Text(
        'Version ${content.version}',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.faint, fontSize: 11.5),
      ),
      const SizedBox(height: 18),
      const Text(
        'Required Parental Consent',
        style: TextStyle(
          color: AppColors.navy,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 10),
    ];
  }
}

class _ConsentSidebar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.asset(
            'assets/images/parental_consent.png',
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Parents and children learning safely with Shater.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFCBD5E1),
            fontSize: 13,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.softBlue,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.blueDeep, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 12.8,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsentCheckbox extends StatelessWidget {
  const _ConsentCheckbox({
    required this.value,
    required this.onChanged,
    required this.richText,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final TextSpan richText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 12, 14, 12),
        decoration: BoxDecoration(
          color: value ? AppColors.softBlue : AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: value ? AppColors.blue : AppColors.border,
            width: value ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: value,
              onChanged: (checked) => onChanged(checked ?? false),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text.rich(
                  richText,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.cloud_off_rounded, color: AppColors.muted, size: 42),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
        ),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    );
  }
}
