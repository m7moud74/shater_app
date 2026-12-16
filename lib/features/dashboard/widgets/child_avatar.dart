import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// A friendly generated avatar used for child profiles.
///
/// The Shater children API only stores a nickname and a birthdate. Avatars are
/// saved on the device keyed by child id, with a deterministic fallback derived
/// from the child id when no local choice exists yet.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({super.key, this.index = 0, this.size = 56});

  final int index;
  final double size;

  /// Returns the saved avatar choice or a stable fallback for [childId].
  static int resolveIndex(String childId, int? avatarIndex) {
    return avatarIndex ?? (childId.hashCode.abs() % count);
  }

  static const _palette = [
    Color(0xFFD7E94E),
    Color(0xFF1F9D55),
    Color(0xFF2D9CDB),
    Color(0xFF6C7BE8),
    Color(0xFFE1568A),
    Color(0xFF7FD8D8),
    Color(0xFFF2B84B),
    Color(0xFFE25B4B),
  ];

  static const count = 8;

  @override
  Widget build(BuildContext context) {
    final color = _palette[index % _palette.length];
    final shape = index % 4;

    final decoration = BoxDecoration(
      color: color,
      shape: shape == 1 ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: shape == 1
          ? null
          : BorderRadius.circular(shape == 3 ? size * 0.44 : size * 0.3),
    );

    return Container(
      width: size,
      height: size,
      decoration: decoration,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Eye(size: size),
                SizedBox(width: size * 0.13),
                _Eye(size: size),
              ],
            ),
            SizedBox(height: size * 0.06),
            SizedBox(
              width: size * 0.32,
              height: size * 0.16,
              child: CustomPaint(painter: _SmilePainter(stroke: size * 0.045)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Eye extends StatelessWidget {
  const _Eye({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * 0.075,
      height: size * 0.16,
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}

class _SmilePainter extends CustomPainter {
  const _SmilePainter({required this.stroke});

  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size.width / 2, size.height * 2.1, size.width, 0);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SmilePainter oldDelegate) => oldDelegate.stroke != stroke;
}
