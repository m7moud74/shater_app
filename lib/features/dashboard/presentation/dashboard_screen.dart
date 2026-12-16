import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../parent/domain/parent_models.dart';
import '../../parent/state/parent_bloc.dart';
import '../../parent/state/parent_state.dart';
import '../widgets/child_avatar.dart';
import '../widgets/dashboard_page_scaffold.dart';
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

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ParentBloc, ParentState>(
      builder: (context, parent) {
        final children = parent.children;
        final canAdd = children.length < AppConfig.maxChildrenPerParent;
        void onAdd() => context.push('/dashboard/children/new');
        void onEdit(ChildProfile child) =>
            context.push('/dashboard/children/${child.id}/edit', extra: child);
        Future<void> onRetry() => context.read<ParentBloc>().load();

        if (widget.tab == DashboardTab.children) {
          return _ChildrenPage(
            children: children,
            loading: parent.loading,
            approved: parent.approved,
            error: parent.error,
            canAdd: canAdd,
            onAdd: onAdd,
            onEdit: onEdit,
            onRetry: onRetry,
          );
        }

        return _OverviewPage(
          children: children,
          loading: parent.loading,
          error: parent.error,
          canAdd: canAdd,
          onAdd: onAdd,
          onEdit: onEdit,
          onRetry: onRetry,
        );
      },
    );
  }
}

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({
    required this.children,
    required this.loading,
    required this.error,
    required this.canAdd,
    required this.onAdd,
    required this.onEdit,
    required this.onRetry,
  });

  final List<ChildProfile> children;
  final bool loading;
  final String? error;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<ChildProfile> onEdit;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return DashboardPageScaffold(
      tab: DashboardTab.overview,
      onRefresh: onRetry,
      children: [
        DashboardTopBar(
          onNotifications: () => showDashboardNotifications(context),
        ),
        const SizedBox(height: 30),
        _ChildrenSection(
          children: children,
          loading: loading,
          canAdd: canAdd,
          onAdd: onAdd,
          onEdit: onEdit,
        ),
        const SizedBox(height: 26),
        _TwoColumn(
          left: _LearningProgressCard(hasChildren: children.isNotEmpty),
          right: _WeeklySummaryCard(hasChildren: children.isNotEmpty),
        ),
        const SizedBox(height: 20),
        const _TwoColumn(
          left: _ActivityCard(
            title: 'Recent Activity',
            badge: 'No Events',
            icon: Icons.history_rounded,
            message: 'No Learning Activity',
            detail:
                'Once your child completes a lesson, solves a puzzle, or '
                'unlocks a badge, a live timeline will appear here.',
          ),
          right: _ActivityCard(
            title: 'Achievement & Rewards',
            badge: '0 Total XP',
            icon: Icons.emoji_events_outlined,
            message: 'No Learning Activity',
            detail:
                'Once your child completes a lesson, solves a puzzle, or '
                'unlocks a badge, a live timeline will appear here.',
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 18),
          DashboardErrorBanner(message: error!, onRetry: onRetry),
        ],
      ],
    );
  }
}

class _ChildrenPage extends StatelessWidget {
  const _ChildrenPage({
    required this.children,
    required this.loading,
    required this.approved,
    required this.error,
    required this.canAdd,
    required this.onAdd,
    required this.onEdit,
    required this.onRetry,
  });

  final List<ChildProfile> children;
  final bool loading;
  final bool approved;
  final String? error;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<ChildProfile> onEdit;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return DashboardPageScaffold(
      tab: DashboardTab.children,
      onRefresh: onRetry,
      children: [
        DashboardTopBar(
          title: 'My Children',
          subtitle: 'Manage your child profiles, avatars and learning setup.',
          onNotifications: () => showDashboardNotifications(context),
        ),
        const SizedBox(height: 26),
        _ChildrenHeaderCard(
          count: children.length,
          canAdd: canAdd,
          onAdd: onAdd,
        ),
        if (loading && children.isEmpty) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(minHeight: 3),
        ],
        if (error != null) ...[
          const SizedBox(height: 16),
          DashboardErrorBanner(message: error!, onRetry: onRetry),
        ],
        const SizedBox(height: 18),
        if (children.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 800 ? 2 : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 14) / columns;

              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final child in children)
                    SizedBox(
                      width: width,
                      child: _ChildProfileCard(
                        child: child,
                        onEdit: () => onEdit(child),
                      ),
                    ),
                ],
              );
            },
          )
        else if (!loading)
          _EmptyChildrenState(canAdd: canAdd, onAdd: onAdd),
        const SizedBox(height: 18),
        _ConsentCard(approved: approved),
      ],
    );
  }
}

class _ChildrenHeaderCard extends StatelessWidget {
  const _ChildrenHeaderCard({
    required this.count,
    required this.canAdd,
    required this.onAdd,
  });

  final int count;
  final bool canAdd;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    const limit = AppConfig.maxChildrenPerParent;
    final summary = count == 0
        ? 'Create up to $limit child profiles. Each profile gets a nickname, '
              'a birthdate and a fun avatar.'
        : canAdd
        ? 'You are using $count of $limit profiles. Add another child to '
              'personalize their learning.'
        : 'You reached the limit of $limit child profiles.';

    final info = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.people_outline_rounded,
            color: AppColors.blueDeep,
            size: 23,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Child profiles',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                summary,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final button = FilledButton.icon(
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
    );

    return DashboardCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [info, const SizedBox(height: 14), button],
            );
          }
          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 16),
              button,
            ],
          );
        },
      ),
    );
  }
}

class _ChildProfileCard extends StatelessWidget {
  const _ChildProfileCard({required this.child, required this.onEdit});

  final ChildProfile child;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final avatarIndex = ChildAvatar.resolveIndex(child.id, child.avatarIndex);
    final age = _ageLabel(child.birthdate);
    final birthday = _birthdayLabel(child.birthdate);

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onEdit,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSoft),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ChildAvatar(index: avatarIndex, size: 64),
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
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          age == null
                              ? 'Learning profile'
                              : '$age · Learning profile',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.2,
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
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MetaChip(
                    icon: Icons.cake_outlined,
                    label: birthday ?? 'Birthday not set',
                  ),
                  const _MetaChip(
                    icon: Icons.code_rounded,
                    label: 'Coding track',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit profile'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    textStyle: const TextStyle(
                      fontFamily: AppFonts.family,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.blueDeep),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.blueDeep,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyChildrenState extends StatelessWidget {
  const _EmptyChildrenState({required this.canAdd, required this.onAdd});

  final bool canAdd;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              color: AppColors.softBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.child_care_rounded,
              color: AppColors.blueDeep,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No child profiles yet',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: const Text(
              'Add your first child profile to unlock personalized coding '
              'tracks and progress tracking.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12.8,
                height: 1.5,
              ),
            ),
          ),
          if (canAdd) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add your first child'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                textStyle: const TextStyle(
                  fontFamily: AppFonts.family,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({required this.approved});

  final bool approved;

  @override
  Widget build(BuildContext context) {
    final info = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: approved ? const Color(0xFFE9FBF0) : AppColors.softBlue,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            approved ? Icons.verified_user_outlined : Icons.shield_outlined,
            color: approved ? AppColors.success : AppColors.blueDeep,
            size: 21,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Parental consent',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                approved
                    ? 'Consent is approved for this account. Review the '
                          'document any time.'
                    : 'Review and approve the parental consent before adding '
                          'a child profile.',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.2,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final button = OutlinedButton.icon(
      onPressed: () => context.push('/parental-consent'),
      icon: const Icon(Icons.description_outlined, size: 16),
      label: const Text('Review document'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 38),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        textStyle: const TextStyle(
          fontFamily: AppFonts.family,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return DashboardCard(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [info, const SizedBox(height: 12), button],
            );
          }
          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 14),
              button,
            ],
          );
        },
      ),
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
  });

  final List<ChildProfile> children;
  final bool loading;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<ChildProfile> onEdit;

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
    final avatarIndex = ChildAvatar.resolveIndex(child.id, child.avatarIndex);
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
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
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

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String? _birthdayLabel(DateTime? date) {
  if (date == null) return null;
  return '${_monthNames[date.month - 1]} ${date.day}, ${date.year}';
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
