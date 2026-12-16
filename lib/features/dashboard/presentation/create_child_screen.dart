import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/widgets/simple_page_scaffold.dart';
import '../../parent/domain/parent_models.dart';
import '../../parent/state/parent_bloc.dart';
import '../widgets/child_avatar.dart';

class CreateChildScreen extends StatefulWidget {
  const CreateChildScreen({super.key, this.initial, this.today});

  final ChildProfile? initial;

  /// Overrides `DateTime.now()` so widget tests and goldens are deterministic.
  final DateTime? today;

  @override
  State<CreateChildScreen> createState() => _CreateChildScreenState();
}

class _CreateChildScreenState extends State<CreateChildScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nickname;
  late DateTime _birthdate;
  late int _avatarIndex;
  String _startingPoint = 'coding';

  bool _submitting = false;
  String? _error;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final now = widget.today ?? DateTime.now();
    _nickname = TextEditingController(text: widget.initial?.nickname ?? '');
    _birthdate =
        widget.initial?.birthdate ?? DateTime(now.year - 8, now.month, now.day);
    _avatarIndex = widget.initial == null
        ? 0
        : ChildAvatar.resolveIndex(
            widget.initial!.id,
            widget.initial!.avatarIndex,
          );
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _pickBirthdate() async {
    final now = widget.today ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthdate,
      firstDate: DateTime(now.year - 18),
      lastDate: now,
      helpText: 'Select the birth date',
    );
    if (picked != null && mounted) {
      setState(() => _birthdate = picked);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parent = context.read<ParentBloc>();
    final nickname = _nickname.text.trim();
    setState(() => _submitting = true);

    try {
      if (_editing) {
        await parent.updateChild(
          childId: widget.initial!.id,
          nickname: nickname,
          birthdate: _birthdate,
          avatarIndex: _avatarIndex,
        );
        if (!mounted) return;
        showSuccessSnackBar(context, 'Profile updated.');
        context.go('/dashboard/children');
      } else {
        await parent.addChild(
          nickname: nickname,
          birthdate: _birthdate,
          avatarIndex: _avatarIndex,
        );
        if (!mounted) return;
        final name = Uri.encodeComponent(nickname);
        context.go('/dashboard/children/created?name=$name');
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'ChildProfile.ApprovalRequired') {
        final review = await showDialog<bool>(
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
        if (review == true && mounted) context.push('/parental-consent');
      } else {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String get _birthdateLabel {
    final month = _birthdate.month.toString().padLeft(2, '0');
    final day = _birthdate.day.toString().padLeft(2, '0');
    return '$month/$day/${_birthdate.year}';
  }

  @override
  Widget build(BuildContext context) {
    return SimplePageScaffold(
      onBack: () => context.go('/dashboard/children'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _editing
                  ? "Let's update your child's profile"
                  : "Let's create your child's profile",
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 25,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Tell us a little about your child so we can personalize their '
              'learning journey.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            _SectionCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '1. Basic information',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _FieldLabel("Child's name"),
                    TextFormField(
                      controller: _nickname,
                      maxLength: 100,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        hintText: "Enter your child's name",
                        counterText: '',
                      ),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) {
                          return "Child's name is required";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const _FieldLabel('Date of birth'),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _pickBirthdate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          suffixIcon: Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                          ),
                        ),
                        child: Text(
                          _birthdateLabel,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const _FieldLabel('Choose an avatar'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (var i = 0; i < ChildAvatar.count; i++)
                          _AvatarOption(
                            index: i,
                            selected: _avatarIndex == i,
                            onTap: () => setState(() => _avatarIndex = i),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Avatars are saved on this device and are not shared '
                      'publicly.',
                      style: TextStyle(color: AppColors.faint, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '2. Choose starting point',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final vertical = constraints.maxWidth < 560;
                      final blocks = _StartingPointCard(
                        icon: Icons.extension_rounded,
                        title: 'Visual Blocks',
                        description:
                            'Drag-and-drop logic puzzles, interactive stories, '
                            'and beginner game loops.',
                        badge: 'Coming Soon',
                        muted: true,
                        selected: false,
                        onTap: () => showInfoSnackBar(
                          context,
                          'Visual Blocks is coming soon. Coding is available '
                          'now.',
                        ),
                      );
                      final coding = _StartingPointCard(
                        icon: Icons.code_rounded,
                        title: 'Coding',
                        description:
                            'Build strong coding foundations through hands-on '
                            'Python projects.',
                        badge: 'Recommended',
                        selected: _startingPoint == 'coding',
                        onTap: () => setState(() => _startingPoint = 'coding'),
                      );

                      if (vertical) {
                        return Column(
                          children: [
                            blocks,
                            const SizedBox(height: 12),
                            coding,
                          ],
                        );
                      }

                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: blocks),
                            const SizedBox(width: 12),
                            Expanded(child: coding),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              InlineError(message: _error!),
            ],
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final cancel = OutlinedButton(
                  onPressed: _submitting
                      ? null
                      : () => context.go('/dashboard/children'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    textStyle: const TextStyle(
                      fontFamily: AppFonts.family,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Cancel'),
                );
                final submit = FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    _editing ? 'Save changes' : 'Create Child Profile',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    textStyle: const TextStyle(
                      fontFamily: AppFonts.family,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );

                if (constraints.maxWidth < 520) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [submit, const SizedBox(height: 10), cancel],
                  );
                }

                return Row(children: [cancel, const Spacer(), submit]);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.navy,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: child,
    );
  }
}

class _AvatarOption extends StatelessWidget {
  const _AvatarOption({
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.blue : Colors.transparent,
            width: 2,
          ),
        ),
        child: ChildAvatar(index: index, size: 52),
      ),
    );
  }
}

class _StartingPointCard extends StatelessWidget {
  const _StartingPointCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.badge,
    required this.selected,
    required this.onTap,
    this.muted = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final String badge;
  final bool selected;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final accent = muted ? AppColors.faint : AppColors.blue;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: muted ? AppColors.soft : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.blue : AppColors.borderSoft,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: accent, size: 20),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: muted ? AppColors.borderSoft : AppColors.softBlue,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      color: muted ? AppColors.muted : AppColors.blueDeep,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                color: muted ? AppColors.slate : AppColors.navy,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              description,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11.8,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
