import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_logo.dart';
import '../../auth/state/auth_bloc.dart';
import '../../auth/state/auth_state.dart';
import '../../parent/state/parent_bloc.dart';
import '../../parent/state/parent_state.dart';

enum DashboardTab { overview, children, learning, subscription, settings }

/// Parent area shell: navy sidebar on desktop, drawer + app bar on mobile.
class DashboardShell extends StatelessWidget {
  const DashboardShell({super.key, required this.current, required this.child});

  final DashboardTab current;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1024;

        if (wide) {
          return Scaffold(
            backgroundColor: AppColors.soft,
            body: Row(
              children: [
                SizedBox(width: 264, child: _Sidebar(current: current)),
                Expanded(child: child),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.soft,
          appBar: AppBar(
            title: const AppLogo(light: true, height: 26),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 12),
                child: Center(child: UserChip(compact: true)),
              ),
            ],
          ),
          drawer: Drawer(
            child: SafeArea(child: _Sidebar(current: current)),
          ),
          body: child,
        );
      },
    );
  }
}

class UserChip extends StatelessWidget {
  const UserChip({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) => previous.email != current.email,
      builder: (context, auth) {
        final email = auth.email;
        final initials = userInitials(email);

        if (compact) {
          return CircleAvatar(
            radius: 15,
            backgroundColor: AppColors.white,
            child: Text(
              initials,
              style: const TextStyle(
                color: AppColors.blueDeep,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
          decoration: BoxDecoration(
            color: AppColors.blue,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.white,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: AppColors.blueDeep,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 190),
                child: Text(
                  email ?? 'Parent account',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Asks the parent to confirm, then clears the session and returns to login.
Future<void> confirmLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text(
        'You will need to sign in again to manage your children.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Log out'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;
  await context.read<AuthBloc>().logout();
  if (context.mounted) context.go('/login');
}

String userInitials(String? email) {
  if (email == null || email.trim().isEmpty) return 'S';
  final local = email.split('@').first;
  final parts = local
      .split(RegExp(r'[._-]'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'S';
  if (parts.length == 1) {
    final part = parts.first;
    return part.substring(0, part.length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

String displayName(String? email) {
  if (email == null || email.isEmpty) return 'Parent';
  final local = email.split('@').first;
  final first = local.split(RegExp(r'[._-]')).first;
  if (first.isEmpty) return 'Parent';
  return first[0].toUpperCase() + first.substring(1);
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.current});

  final DashboardTab current;

  static const _items = [
    _NavItem(
      tab: DashboardTab.overview,
      label: 'Overview',
      icon: Icons.space_dashboard_outlined,
      route: '/dashboard',
    ),
    _NavItem(
      tab: DashboardTab.children,
      label: 'My Children',
      icon: Icons.people_outline_rounded,
      route: '/dashboard/children',
    ),
    _NavItem(
      tab: DashboardTab.learning,
      label: 'Learning Progress',
      icon: Icons.insights_rounded,
      route: '/dashboard/learning',
    ),
    _NavItem(
      tab: DashboardTab.subscription,
      label: 'Subscription',
      icon: Icons.workspace_premium_outlined,
      route: '/dashboard/subscription',
    ),
    _NavItem(
      tab: DashboardTab.settings,
      label: 'Settings',
      icon: Icons.settings_outlined,
      route: '/dashboard/settings',
    ),
    _NavItem(
      tab: null,
      label: 'Help & Support',
      icon: Icons.help_outline_rounded,
      route: '/parent-help',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) => previous.email != current.email,
      builder: (context, auth) {
        final email = auth.email;
        return BlocBuilder<ParentBloc, ParentState>(
          builder: (context, parent) {
            return ColoredBox(
              color: AppColors.navy,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AppLogo(light: true, height: 32),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        for (final item in _items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: _NavTile(
                              item: item,
                              selected: item.tab == current,
                            ),
                          ),
                        const SizedBox(height: 12),
                        Divider(
                          color: Colors.white.withValues(alpha: 0.12),
                          height: 1,
                        ),
                        const SizedBox(height: 12),
                        _LogoutTile(onTap: () => confirmLogout(context)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: AppColors.yellow,
                            child: Text(
                              userInitials(email),
                              style: const TextStyle(
                                color: AppColors.navy,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  email ?? 'Parent account',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Free Plan · ${parent.children.length} '
                                  '${parent.children.length == 1 ? 'Child' : 'Children'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.55),
                                    fontSize: 10.5,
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
              ),
            );
          },
        );
      },
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.tab,
    required this.label,
    required this.icon,
    required this.route,
  });

  final DashboardTab? tab;
  final String label;
  final IconData icon;
  final String route;
}

class _LogoutTile extends StatelessWidget {
  const _LogoutTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(
                Icons.logout_rounded,
                size: 19,
                color: Colors.white.withValues(alpha: 0.78),
              ),
              const SizedBox(width: 12),
              Text(
                'Log out',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.item, required this.selected});

  final _NavItem item;
  final bool selected;

  void _open(BuildContext context) {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold?.hasDrawer ?? false) {
      Navigator.of(context).pop();
    }
    if (item.route == '/parent-help') {
      context.push(item.route);
    } else {
      context.go(item.route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.blue : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(
                item.icon,
                size: 19,
                color: selected
                    ? AppColors.white
                    : Colors.white.withValues(alpha: 0.78),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected
                        ? AppColors.white
                        : Colors.white.withValues(alpha: 0.78),
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
