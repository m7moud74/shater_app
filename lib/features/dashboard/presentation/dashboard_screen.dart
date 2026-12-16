import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/ui/feedback.dart';
import '../../auth/state/auth_bloc.dart';
import '../../auth/state/auth_state.dart';
import '../../parent/domain/parent_models.dart';
import '../../parent/state/parent_bloc.dart';
import '../../parent/state/parent_state.dart';
import '../widgets/child_avatar.dart';
import 'dashboard_shell.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.tab = DashboardTab.overview});

  final DashboardTab tab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ParentBloc>().load();
    });
  }

  void _notifications() {
    showInfoSnackBar(context, 'You are all caught up — no new notifications.');
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) => previous.email != current.email,
      builder: (context, auth) {
        return BlocBuilder<ParentBloc, ParentState>(
          builder: (context, parent) {
            final children = parent.children;

            return DashboardShell(
              current: widget.tab,
              child: RefreshIndicator(
                onRefresh: () => context.read<ParentBloc>().load(),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final contentWidth = constraints.maxWidth > 1180
                        ? 1120.0
                        : constraints.maxWidth;

                    return Center(
                      child: SizedBox(
                        width: contentWidth,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(24, 30, 24, 48),
                          children: [
                            _TopBar(
                              email: auth.email,
                              onNotifications: _notifications,
                            ),
                            const SizedBox(height: 30),
                            _ChildrenSection(
                              children: children,
                              loading: parent.loading,
                              canAdd:
                                  children.length <
                                  AppConfig.maxChildrenPerParent,
                              onAdd: () =>
                                  context.push('/dashboard/children/new'),
                              onEdit: (child) => context.push(
                                '/dashboard/children/${child.id}/edit',
                              ),
                              onRetry: () => context.read<ParentBloc>().load(),
                            ),
                            const SizedBox(height: 26),
                            _TwoColumn(
                              left: _LearningProgressCard(
                                hasChildren: children.isNotEmpty,
                              ),
                              right: _WeeklySummaryCard(
                                hasChildren: children.isNotEmpty,
                              ),
                            ),
                            const SizedBox(height: 20),
                            _TwoColumn(
                              left: const _ActivityCard(
                                title: 'Recent Activity',
                                badge: 'No Events',
                                icon: Icons.history_rounded,
                                message: 'No Learning Activity',
                                detail:
                                    'Once your child completes a lesson, solves a '
                                    'puzzle, or unlocks a badge, a live timeline will '
                                    'appear here.',
                              ),
                              right: const _ActivityCard(
                                title: 'Achievement & Rewards',
                                badge: '0 Total XP',
                                icon: Icons.emoji_events_outlined,
                                message: 'No Learning Activity',
                                detail:
                                    'Once your child completes a lesson, solves a '
                                    'puzzle, or unlocks a badge, a live timeline will '
                                    'appear here.',
                              ),
                            ),
                            if (parent.error != null) ...[
                              const SizedBox(height: 18),
                              Text(
                                parent.error!,
                                style: const TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.email, required this.onNotifications});

  final String? email;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final greeting = email == null
        ? 'Welcome to Shater!'
        : 'Welcome to Shater, ${displayName(email)}!';

    return LayoutBuilder(
      builder: (context, constraints) {
        final text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 25,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your parent account is ready. Add your first child profile to '
              'start tracking their coding journey.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        );

        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderSoft),
              ),
              child: IconButton(
                tooltip: 'Notifications',
                onPressed: onNotifications,
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  size: 21,
                  color: AppColors.blueDeep,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const UserChip(),
          ],
        );

        if (constraints.maxWidth < 720) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              const SizedBox(height: 16),
              Align(alignment: Alignment.centerRight, child: actions),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: text),
            const SizedBox(width: 20),
            actions,
          ],
        );
      },
    );
  }
}

class _ChildrenSection extends StatelessWidget {
  const _ChildrenSection({
    required this.children,
    required this.loading,
    required this.canAdd,
    required this.onAdd,
    required this.onEdit,
    required this.onRetry,
  });

  final List<ChildProfile> children;
  final bool loading;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<ChildProfile> onEdit;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'My Children',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: canAdd ? onAdd : null,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Child'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 42),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                textStyle: const TextStyle(
                  fontFamily: AppFonts.family,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          canAdd
              ? 'Add a child profile to unlock personalized coding tracks and '
                    'progress tracking.'
              : 'You reached the limit of '
                    '${AppConfig.maxChildrenPerParent} child profiles.',
          style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
        ),
        if (loading && children.isEmpty) ...[
          const SizedBox(height: 18),
          const LinearProgressIndicator(minHeight: 3),
        ],
        if (children.isNotEmpty) ...[
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 760 ? 2 : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 14) / columns;

              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final child in children)
                    SizedBox(
                      width: width,
                      child: _ChildCard(
                        child: child,
                        onEdit: () => onEdit(child),
                      ),
                    ),
                ],
              );
            },
          ),
        ] else if (!loading) ...[
          const SizedBox(height: 16),
          _EmptyChildrenCard(onAdd: canAdd ? onAdd : null),
        ],
      ],
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.child, required this.onEdit});

  final ChildProfile child;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final avatarIndex =
        child.avatarIndex ?? (child.id.hashCode.abs() % ChildAvatar.count);
    final age = _ageLabel(child.birthdate);

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onEdit,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSoft),
          ),
          child: Row(
            children: [
              ChildAvatar(index: avatarIndex, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      child.nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      age == null
                          ? 'Learning profile'
                          : '$age · Learning profile',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit profile',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                color: AppColors.slate,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyChildrenCard extends StatelessWidget {
  const _EmptyChildrenCard({this.onAdd});

  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.softBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.child_care_rounded,
              color: AppColors.blueDeep,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text(
              'No child profiles yet. Add your first child to start their '
              'learning journey.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12.8,
                height: 1.45,
              ),
            ),
          ),
          if (onAdd != null) ...[
            const SizedBox(width: 10),
            TextButton(onPressed: onAdd, child: const Text('Add now')),
          ],
        ],
      ),
    );
  }
}

class _TwoColumn extends StatelessWidget {
  const _TwoColumn({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 780) {
          return Column(children: [left, const SizedBox(height: 16), right]);
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: left),
              const SizedBox(width: 18),
              Expanded(child: right),
            ],
          ),
        );
      },
    );
  }
}

class _LearningProgressCard extends StatelessWidget {
  const _LearningProgressCard({required this.hasChildren});

  final bool hasChildren;

  @override
  Widget build(BuildContext context) {
    return _OverviewCard(
      title: 'Learning Progress',
      subtitle: hasChildren
          ? 'Updates automatically as your child completes lessons.'
          : 'Waiting for your first child profile',
      child: Column(
        children: [
          Row(
            children: const [
              Expanded(
                child: _MiniStat(label: 'Overall', value: '0%'),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _MiniStat(label: 'Lessons', value: '0 / 35'),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _MiniStat(label: 'Streak', value: '0 Days'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ChartPlaceholder(
            title: 'Progress Over Time',
            badge: 'No Lessons Yet',
            labels: const [
              'WK1',
              'WK2',
              'WK3',
              'WK4',
              'WK5',
              'WK6',
              'WK7',
              'WK8',
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklySummaryCard extends StatelessWidget {
  const _WeeklySummaryCard({required this.hasChildren});

  final bool hasChildren;

  @override
  Widget build(BuildContext context) {
    return _OverviewCard(
      title: 'Weekly Learning Summary',
      subtitle: hasChildren
          ? "This week's activity is updated automatically"
          : 'Waiting for your first child profile',
      child: Column(
        children: [
          Row(
            children: const [
              Expanded(
                child: _MiniStat(label: 'Lessons', value: '0'),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _MiniStat(label: 'Time Spent', value: '0'),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _MiniStat(label: 'Challenges', value: '0'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ChartPlaceholder(
            title: 'Daily Minutes',
            badge: 'Mon - Sat',
            labels: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
            bars: true,
          ),
        ],
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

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
          Text(
            title,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPlaceholder extends StatelessWidget {
  const _ChartPlaceholder({
    required this.title,
    required this.badge,
    required this.labels,
    this.bars = false,
  });

  final String title;
  final String badge;
  final List<String> labels;
  final bool bars;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.slate,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                badge,
                style: const TextStyle(color: AppColors.faint, fontSize: 10.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 54,
            width: double.infinity,
            child: CustomPaint(
              painter: bars ? _BarsPainter() : _DashedLinePainter(),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final label in labels)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.faint,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.1;

    const dash = 5.0;
    const gap = 5.0;
    final y = size.height / 2;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset(x + dash, y), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) => false;
}

class _BarsPainter extends CustomPainter {
  static const _heights = [0.22, 0.38, 0.28, 0.5, 0.34, 0.18, 0.26];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.softBlue;
    final baseline = size.height - 1;
    final slot = size.width / _heights.length;

    for (var i = 0; i < _heights.length; i++) {
      final barHeight = size.height * _heights[i];
      final left = i * slot + slot * 0.28;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, baseline - barHeight, slot * 0.44, barHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, paint);
    }

    canvas.drawLine(
      Offset(0, baseline),
      Offset(size.width, baseline),
      Paint()
        ..color = AppColors.borderSoft
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_BarsPainter oldDelegate) => false;
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.title,
    required this.badge,
    required this.icon,
    required this.message,
    required this.detail,
  });

  final String title;
  final String badge;
  final IconData icon;
  final String message;
  final String detail;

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
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                badge,
                style: const TextStyle(color: AppColors.faint, fontSize: 10.5),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.softBlue,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.blueDeep, size: 21),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

String? _ageLabel(DateTime? birthdate) {
  if (birthdate == null) return null;
  final now = DateTime.now();
  var months = (now.year - birthdate.year) * 12 + (now.month - birthdate.month);
  if (now.day < birthdate.day) months -= 1;
  if (months < 0) return null;
  final years = months ~/ 12;
  if (years < 1) return 'Under 1 year old';
  return years == 1 ? '1 year old' : '$years years old';
}
