import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/state/auth_bloc.dart';
import '../../auth/state/auth_state.dart';
import '../../parent/domain/parent_models.dart';
import '../../parent/state/parent_bloc.dart';
import '../../parent/state/parent_state.dart';
import '../widgets/child_avatar.dart';
import '../widgets/dashboard_page_scaffold.dart';
import 'dashboard_shell.dart';

class LearningProgressScreen extends StatelessWidget {
  const LearningProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ParentBloc, ParentState>(
      builder: (context, parent) {
        final children = parent.children;
        return DashboardPageScaffold(
          tab: DashboardTab.learning,
          onRefresh: () => context.read<ParentBloc>().load(),
          children: [
            DashboardTopBar(
              title: 'Learning Progress',
              subtitle:
                  'Follow each child’s coding journey as lessons are '
                  'completed.',
              onNotifications: () => showDashboardNotifications(context),
            ),
            const SizedBox(height: 24),
            _ProgressStatGrid(hasChildren: children.isNotEmpty),
            const SizedBox(height: 18),
            const DashboardCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Progress Over Time',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Weekly lesson completion appears here once learning '
                    'activity starts.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                  SizedBox(height: 18),
                  _WeeklyBars(),
                  SizedBox(height: 8),
                  _WeekLabels(),
                ],
              ),
            ),
            const SizedBox(height: 18),
            DashboardCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Per-child progress',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Each child profile gets its own track and badges.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (children.isEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'No child profiles yet. Add a child to start '
                          'tracking their progress.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: () =>
                              context.push('/dashboard/children/new'),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add a child profile'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            textStyle: const TextStyle(
                              fontFamily: AppFonts.family,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) const Divider(height: 22),
                      _ChildProgressRow(child: children[i]),
                    ],
                ],
              ),
            ),
            if (parent.error != null) ...[
              const SizedBox(height: 16),
              DashboardErrorBanner(
                message: parent.error!,
                onRetry: () => context.read<ParentBloc>().load(),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ProgressStatGrid extends StatelessWidget {
  const _ProgressStatGrid({required this.hasChildren});

  final bool hasChildren;

  @override
  Widget build(BuildContext context) {
    const stats = [
      (
        icon: Icons.insights_rounded,
        label: 'Overall',
        value: '0%',
        accent: AppColors.blue,
      ),
      (
        icon: Icons.menu_book_rounded,
        label: 'Lessons',
        value: '0 / 35',
        accent: AppColors.success,
      ),
      (
        icon: Icons.local_fire_department_rounded,
        label: 'Streak',
        value: '0 Days',
        accent: Color(0xFFF59E0B),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 3 : 1;
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final stat in stats)
              SizedBox(
                width: width,
                child: DashboardCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: stat.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(stat.icon, color: stat.accent, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stat.label,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              stat.value,
                              style: const TextStyle(
                                color: AppColors.navy,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _WeeklyBars extends StatelessWidget {
  const _WeeklyBars();

  static const _heights = [18.0, 30.0, 22.0, 38.0, 26.0, 14.0, 20.0, 16.0];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final height in _heights)
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  widthFactor: 0.42,
                  heightFactor: height / 76,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.softBlue,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(5),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WeekLabels extends StatelessWidget {
  const _WeekLabels();

  @override
  Widget build(BuildContext context) {
    const labels = ['WK1', 'WK2', 'WK3', 'WK4', 'WK5', 'WK6', 'WK7', 'WK8'];
    return Row(
      children: [
        for (final label in labels)
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.faint, fontSize: 10),
            ),
          ),
      ],
    );
  }
}

class _ChildProgressRow extends StatelessWidget {
  const _ChildProgressRow({required this.child});

  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ChildAvatar(
          index: ChildAvatar.resolveIndex(child.id, child.avatarIndex),
          size: 42,
        ),
        const SizedBox(width: 12),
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
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: const LinearProgressIndicator(
                  value: 0,
                  minHeight: 6,
                  backgroundColor: AppColors.borderSoft,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          '0%',
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ParentBloc, ParentState>(
      builder: (context, parent) {
        final count = parent.children.length;
        const limit = AppConfig.maxChildrenPerParent;
        final progress = (count / limit).clamp(0.0, 1.0);

        return DashboardPageScaffold(
          tab: DashboardTab.subscription,
          onRefresh: () => context.read<ParentBloc>().load(),
          children: [
            DashboardTopBar(
              title: 'Subscription',
              subtitle: 'Your current plan and child profile limits.',
              onNotifications: () => showDashboardNotifications(context),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.yellow,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.workspace_premium_outlined,
                          color: AppColors.navy,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Free Plan',
                              style: TextStyle(
                                color: AppColors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Current plan',
                              style: TextStyle(
                                color: AppColors.yellowSoft,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.yellow.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'Active',
                          style: TextStyle(
                            color: AppColors.yellow,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Every parent account starts on the Free Plan and can '
                    'create up to $limit child profiles.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12.8,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Wrap(
                    spacing: 16,
                    runSpacing: 10,
                    children: [
                      _PlanFeature(label: 'Up to 3 child profiles'),
                      _PlanFeature(label: 'Personalized coding track'),
                      _PlanFeature(label: 'Consent & privacy controls'),
                      _PlanFeature(label: 'Progress overview'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            DashboardCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Child profiles',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '$count / $limit',
                        style: const TextStyle(
                          color: AppColors.blueDeep,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: AppColors.borderSoft,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    count >= limit
                        ? 'You reached the limit of $limit child profiles.'
                        : '${limit - count} more '
                              '${limit - count == 1 ? 'profile' : 'profiles'} '
                              'available on your plan.',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.3,
                      height: 1.45,
                    ),
                  ),
                  if (count < limit) ...[
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => context.push('/dashboard/children/new'),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add a child profile'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        textStyle: const TextStyle(
                          fontFamily: AppFonts.family,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            DashboardCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.softBlue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.blueDeep,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Paid plans coming soon',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Paid learning plans are not available yet. Your '
                          'Free Plan stays active until upgrades launch.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12.2,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PlanFeature extends StatelessWidget {
  const _PlanFeature({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.yellow,
          size: 16,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) =>
          previous.email != current.email ||
          previous.fullName != current.fullName,
      builder: (context, auth) {
        return BlocBuilder<ParentBloc, ParentState>(
          builder: (context, parent) {
            final count = parent.children.length;
            return DashboardPageScaffold(
              tab: DashboardTab.settings,
              onRefresh: () => context.read<ParentBloc>().load(),
              children: [
                DashboardTopBar(
                  title: 'Settings',
                  subtitle: 'Account details, consent and session controls.',
                  onNotifications: () => showDashboardNotifications(context),
                ),
                const SizedBox(height: 24),
                DashboardCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.yellow,
                        child: Text(
                          auth.initials,
                          style: const TextStyle(
                            color: AppColors.navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              auth.accountLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.navy,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Free Plan · $count '
                              '${count == 1 ? 'Child' : 'Children'}',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.softBlue,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'Parent',
                          style: TextStyle(
                            color: AppColors.blueDeep,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                DashboardCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      _SettingsTile(
                        icon: Icons.shield_outlined,
                        title: 'Parental consent',
                        subtitle:
                            'Review how Shater protects your child’s data.',
                        onTap: () => context.push('/parental-consent'),
                      ),
                      const Divider(height: 1, indent: 58),
                      _SettingsTile(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privacy Policy',
                        subtitle: 'How we collect and protect information.',
                        onTap: () => context.push('/privacy-policy'),
                      ),
                      const Divider(height: 1, indent: 58),
                      _SettingsTile(
                        icon: Icons.description_outlined,
                        title: 'Terms of Service',
                        subtitle: 'Rules for using the Shater platform.',
                        onTap: () => context.push('/terms-of-service'),
                      ),
                      const Divider(height: 1, indent: 58),
                      _SettingsTile(
                        icon: Icons.help_outline_rounded,
                        title: 'Help & Support',
                        subtitle: 'Reach us at ${AppConfig.supportEmail}.',
                        onTap: () => context.push('/parent-help'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                DashboardCard(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final text = const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Session',
                            style: TextStyle(
                              color: AppColors.navy,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Sign out of this device. Your child profiles stay '
                            'saved on the Shater servers.',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        ],
                      );
                      final button = OutlinedButton.icon(
                        onPressed: () => confirmLogout(context),
                        icon: const Icon(Icons.logout_rounded, size: 17),
                        label: const Text('Log out'),
                      );
                      if (constraints.maxWidth < 520) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [text, const SizedBox(height: 12), button],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: text),
                          const SizedBox(width: 14),
                          button,
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.blueDeep, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.faint,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
