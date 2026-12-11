import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import 'dashboard_shell.dart';

/// Shared page for the sidebar sections that do not have data endpoints yet.
class DashboardInfoScreen extends StatelessWidget {
  const DashboardInfoScreen({
    super.key,
    required this.tab,
    required this.title,
    required this.body,
    this.icon = Icons.insights_rounded,
    this.showLogout = false,
  });

  final DashboardTab tab;
  final String title;
  final String body;
  final IconData icon;
  final bool showLogout;

  @override
  Widget build(BuildContext context) {
    return DashboardShell(
      current: tab,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 34, 24, 48),
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This area will grow with the learning features of Shater.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.softBlue,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: AppColors.blueDeep, size: 22),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      body,
                      style: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: () => context.push('/parent-help'),
                      icon: const Icon(Icons.help_outline_rounded, size: 18),
                      label: const Text('Ask for help'),
                    ),
                  ],
                ),
              ),
              if (showLogout) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderSoft),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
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
                        ),
                      ),
                      const SizedBox(width: 14),
                      OutlinedButton.icon(
                        onPressed: () => confirmLogout(context),
                        icon: const Icon(Icons.logout_rounded, size: 17),
                        label: const Text('Log out'),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
