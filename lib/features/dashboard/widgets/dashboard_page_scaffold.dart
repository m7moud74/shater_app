import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/ui/feedback.dart';
import '../../auth/state/auth_bloc.dart';
import '../../auth/state/auth_state.dart';
import '../presentation/dashboard_shell.dart';

/// Shared shell + scrollable content for every parent dashboard section.
class DashboardPageScaffold extends StatelessWidget {
  const DashboardPageScaffold({
    super.key,
    required this.tab,
    required this.children,
    this.onRefresh,
  });

  final DashboardTab tab;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return DashboardShell(
      current: tab,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final contentWidth = constraints.maxWidth > 1180
              ? 1120.0
              : constraints.maxWidth;
          final horizontal = constraints.maxWidth < 600 ? 16.0 : 24.0;

          final list = ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(horizontal, 26, horizontal, 48),
            children: children,
          );

          return Center(
            child: SizedBox(
              width: contentWidth,
              child: onRefresh == null
                  ? list
                  : RefreshIndicator(onRefresh: onRefresh!, child: list),
            ),
          );
        },
      ),
    );
  }
}

/// Greeting/title bar shown at the top of every dashboard page.
class DashboardTopBar extends StatelessWidget {
  const DashboardTopBar({
    super.key,
    required this.onNotifications,
    this.title,
    this.subtitle,
  });

  final String? title;
  final String? subtitle;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (previous, current) =>
          previous.email != current.email ||
          previous.fullName != current.fullName,
      builder: (context, auth) {
        final hasIdentity = auth.email != null || auth.fullName != null;
        final heading =
            title ??
            (hasIdentity
                ? 'Welcome to Shater, ${auth.preferredName}!'
                : 'Welcome to Shater!');
        final description =
            subtitle ??
            'Your parent account is ready. Add your first child profile to '
                'start tracking their coding journey.';

        final text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              heading,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 25,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(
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

        return LayoutBuilder(
          builder: (context, constraints) {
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
      },
    );
  }
}

/// White rounded card used across dashboard pages.
class DashboardCard extends StatelessWidget {
  const DashboardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: child,
    );
  }
}

/// Inline parent error with a retry action.
class DashboardErrorBanner extends StatelessWidget {
  const DashboardErrorBanner({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

void showDashboardNotifications(BuildContext context) {
  showInfoSnackBar(context, 'You are all caught up — no new notifications.');
}
