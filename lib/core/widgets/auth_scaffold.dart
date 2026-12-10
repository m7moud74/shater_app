import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import 'app_logo.dart';

/// Split layout used by the auth / verification / consent screens.
///
/// >= 1024px: dark navy side panel + scrollable form column.
/// < 1024px: single column with a compact logo header.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.side,
    required this.child,
    this.centerVertically = true,
  });

  /// Content rendered inside the navy panel (wide screens only).
  final Widget side;

  final Widget child;
  final bool centerVertically;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1024;

        if (!wide) {
          return Scaffold(
            backgroundColor: AppColors.white,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: AppLogo(height: 32),
                    ),
                    const SizedBox(height: 26),
                    child,
                    const SizedBox(height: 36),
                    const AuthFootnote(),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.white,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: constraints.maxWidth * 0.37,
                child: _SidePanel(child: side),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(40, 24, 40, 22),
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 580),
                            child: Center(
                              child: centerVertically
                                  ? Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 24,
                                      ),
                                      child: child,
                                    )
                                  : child,
                            ),
                          ),
                        ),
                      ),
                      const AuthFootnote(),
                    ],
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

class _SidePanel extends StatelessWidget {
  const _SidePanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.navy,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned(top: -80, right: -70, child: _GlowCircle(size: 240)),
          const Positioned(
            bottom: -90,
            left: -80,
            child: _GlowCircle(size: 240),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(40, 36, 40, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppLogo(light: true, height: 34),
                const Spacer(),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: child,
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0x1F3D6FE8),
      ),
    );
  }
}

class AuthFootnote extends StatelessWidget {
  const AuthFootnote({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.muted, fontSize: 12);

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Row(
        children: [
          Expanded(child: Text('© 2026 Shater Education', style: muted)),
          TextButton(
            onPressed: () => context.push('/privacy-policy'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              foregroundColor: AppColors.muted,
            ),
            child: Text('Privacy', style: muted),
          ),
          TextButton(
            onPressed: () => context.push('/parent-help'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              foregroundColor: AppColors.muted,
            ),
            child: Text('Parent Help', style: muted),
          ),
        ],
      ),
    );
  }
}
