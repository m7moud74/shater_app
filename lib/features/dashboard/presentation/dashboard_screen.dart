import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/widgets/app_logo.dart';
import '../../auth/state/auth_controller.dart';
import '../../parent/domain/parent_models.dart';
import '../../parent/state/parent_controller.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ParentController>().load();
    });
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need your email and password to sign back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final parent = context.read<ParentController>();
    await context.read<AuthController>().logout();
    parent.reset();
    if (mounted) context.go('/');
  }

  Future<void> _addChild() async {
    final parent = context.read<ParentController>();
    final result = await showDialog<_ChildFormResult>(
      context: context,
      builder: (context) => const _AddChildDialog(),
    );
    if (result == null || !mounted) return;

    try {
      await parent.addChild(
        nickname: result.nickname,
        birthdate: result.birthdate,
      );
      if (!mounted) return;
      showSuccessSnackBar(context, '${result.nickname} is ready to learn!');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'ChildProfile.ApprovalRequired') {
        final goToConsent = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Parental consent needed'),
            content: const Text(
              'Please review and approve the parental consent before adding a '
              'child profile.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Later'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Review consent'),
              ),
            ],
          ),
        );
        if (goToConsent == true && mounted) context.go('/parental-consent');
      } else {
        showErrorSnackBar(context, error.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final parent = context.watch<ParentController>();
    final children = parent.children;
    final canAdd = children.length < AppConfig.maxChildrenPerParent;
    final needsConsent = !parent.approved && !parent.loading;

    return Scaffold(
      backgroundColor: AppColors.soft,
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            const AppLogo(light: true, height: 28),
            const SizedBox(width: 14),
            Text(
              'Parent dashboard',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.86),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, size: 20),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<ParentController>().load(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
              children: [
                _Header(email: auth.email),
                const SizedBox(height: 22),
                _StatsRow(
                  childrenCount: children.length,
                  maxChildren: AppConfig.maxChildrenPerParent,
                  approved: parent.approved,
                  email: auth.email,
                ),
                const SizedBox(height: 18),
                if (needsConsent)
                  _ConsentBanner(
                    onReview: () => context.push('/parental-consent'),
                  )
                else if (parent.approved)
                  _ConsentOnFile(
                    onReview: () => context.push('/parental-consent'),
                  ),
                if (needsConsent || parent.approved) const SizedBox(height: 22),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Child profiles',
                        style: TextStyle(
                          color: AppColors.navy,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: canAdd ? _addChild : null,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add child'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  canAdd
                      ? 'Up to ${AppConfig.maxChildrenPerParent} child profiles '
                            'per parent account.'
                      : 'You reached the limit of '
                            '${AppConfig.maxChildrenPerParent} child profiles.',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 16),
                if (parent.loading && children.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (parent.error != null && children.isEmpty)
                  _EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load your children',
                    message: parent.error!,
                    actionLabel: 'Try again',
                    onAction: () => context.read<ParentController>().load(),
                  )
                else if (children.isEmpty)
                  _EmptyState(
                    icon: Icons.child_care_rounded,
                    title: 'No child profiles yet',
                    message:
                        'Add your child\'s nickname and birth month so Rafiq '
                        'can tailor lessons to their age.',
                    actionLabel: canAdd ? 'Add your first child' : null,
                    onAction: canAdd ? _addChild : null,
                  )
                else
                  for (final child in children)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ChildCard(
                        child: child,
                        onEdit: () => _editChild(child),
                      ),
                    ),
                const SizedBox(height: 28),
                const _NextSteps(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editChild(ChildProfile child) async {
    final result = await showDialog<_ChildFormResult>(
      context: context,
      builder: (context) => _AddChildDialog(initial: child),
    );
    if (result == null || !mounted) return;

    try {
      await context.read<ParentController>().updateChild(
        childId: child.id,
        nickname: result.nickname,
        birthdate: result.birthdate,
      );
      if (!mounted) return;
      showSuccessSnackBar(context, 'Profile updated.');
    } on ApiException catch (error) {
      if (!mounted) return;
      showErrorSnackBar(context, error.message);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.email});

  final String? email;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome back!',
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 27,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          email == null
              ? 'Manage your family and learning settings.'
              : 'Signed in as $email',
          style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.childrenCount,
    required this.maxChildren,
    required this.approved,
    required this.email,
  });

  final int childrenCount;
  final int maxChildren;
  final bool approved;
  final String? email;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StatCard(
        icon: Icons.child_care_rounded,
        label: 'Child profiles',
        value: '$childrenCount / $maxChildren',
        detail: childrenCount == 0 ? 'None added yet' : 'Active profiles',
      ),
      _StatCard(
        icon: approved ? Icons.verified_user_rounded : Icons.gpp_maybe_rounded,
        label: 'Parental consent',
        value: approved ? 'Approved' : 'Pending',
        detail: approved ? 'Saved on record' : 'Action needed',
        color: approved ? AppColors.success : const Color(0xFFB45309),
      ),
      _StatCard(
        icon: Icons.alternate_email_rounded,
        label: 'Signed in as',
        value: email ?? 'Parent account',
        detail: 'Secure session',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 640) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  Expanded(child: cards[i]),
                  if (i != cards.length - 1) const SizedBox(width: 12),
                ],
              ],
            ),
          );
        }

        return Column(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              cards[i],
              if (i != cards.length - 1) const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppColors.blueDeep;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent == AppColors.blueDeep ? AppColors.navy : accent,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: const TextStyle(color: AppColors.faint, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _ConsentOnFile extends StatelessWidget {
  const _ConsentOnFile({required this.onReview});

  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            color: AppColors.success,
            size: 22,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Parental consent is on file',
                  style: TextStyle(
                    color: Color(0xFF166534),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'You can revisit the consent document at any time.',
                  style: TextStyle(
                    color: Color(0xFF166534),
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onReview,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF166534),
            ),
            child: const Text('Review', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _ConsentBanner extends StatelessWidget {
  const _ConsentBanner({required this.onReview});

  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, color: Color(0xFFB45309), size: 22),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Parental consent',
                  style: TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Review how Shater uses your child\'s data. Approval is '
                  'required before adding a learning profile.',
                  style: TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onReview,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.yellow,
              foregroundColor: AppColors.navy,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: const Text('Review', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.child, required this.onEdit});

  final ChildProfile child;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final age = _ageLabel(child.birthdate);
    final initial = child.nickname.isEmpty
        ? '?'
        : child.nickname.characters.first.toUpperCase();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                color: AppColors.blueDeep,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.nickname,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  age ?? 'Birth month not set',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit profile',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 19),
            color: AppColors.slate,
          ),
        ],
      ),
    );
  }

  String? _ageLabel(DateTime? birthdate) {
    if (birthdate == null) return null;
    final now = DateTime.now();
    var months =
        (now.year - birthdate.year) * 12 + (now.month - birthdate.month);
    if (now.day < birthdate.day) months -= 1;
    if (months < 0) return null;
    final years = months ~/ 12;
    if (years < 1) return 'Under 1 year old';
    return years == 1 ? '1 year old' : '$years years old';
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.blueDeep),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _NextSteps extends StatelessWidget {
  const _NextSteps();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Learning features are on the way',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Coding lessons, Rafiq hints and weekly progress reports are being '
            'connected to this app. Your family profiles are saved on the '
            'Shater servers today, so nothing will be lost.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12.8,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => context.push('/parent-help'),
            icon: const Icon(Icons.help_outline_rounded, size: 18),
            label: const Text('Parent help'),
          ),
        ],
      ),
    );
  }
}

class _ChildFormResult {
  const _ChildFormResult({required this.nickname, required this.birthdate});

  final String nickname;
  final DateTime birthdate;
}

class _AddChildDialog extends StatefulWidget {
  const _AddChildDialog({this.initial});

  final ChildProfile? initial;

  @override
  State<_AddChildDialog> createState() => _AddChildDialogState();
}

class _AddChildDialogState extends State<_AddChildDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nickname;
  late DateTime _birthdate;

  @override
  void initState() {
    super.initState();
    _nickname = TextEditingController(text: widget.initial?.nickname ?? '');
    _birthdate =
        widget.initial?.birthdate ??
        DateTime(DateTime.now().year - 8, DateTime.now().month, 1);
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _pickBirthdate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthdate,
      firstDate: DateTime(now.year - 18),
      lastDate: now,
      helpText: 'Select the birth date',
    );
    if (picked != null) setState(() => _birthdate = picked);
  }

  String get _birthdateLabel {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[_birthdate.month - 1]} ${_birthdate.year}';
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _ChildFormResult(nickname: _nickname.text.trim(), birthdate: _birthdate),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null;
    return AlertDialog(
      title: Text(editing ? 'Edit child profile' : 'Add a child'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Shater stores only the nickname and birth month for age-appropriate '
                'lessons.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nickname,
                autofocus: true,
                maxLength: 100,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Nickname',
                  hintText: 'e.g. Adam',
                  prefixIcon: Icon(Icons.face_rounded, size: 19),
                  counterText: '',
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Nickname is required';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _pickBirthdate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Birth date',
                    prefixIcon: Icon(Icons.cake_outlined, size: 19),
                  ),
                  child: Text(
                    _birthdateLabel,
                    style: const TextStyle(color: AppColors.ink, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(editing ? 'Save' : 'Add child'),
        ),
      ],
    );
  }
}
