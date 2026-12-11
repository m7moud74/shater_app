import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_logo.dart';

/// White top bar + scrollable content used by the child-profile pages.
class SimplePageScaffold extends StatelessWidget {
  const SimplePageScaffold({
    super.key,
    required this.child,
    this.backLabel = 'Back to My Children',
    this.onBack,
  });

  final Widget child;
  final String backLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.soft,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  const AppLogo(height: 30),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: onBack ?? () => context.go('/dashboard'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: Text(backLabel),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(
                        fontFamily: AppFonts.family,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 34, 20, 56),
                child: Center(child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
