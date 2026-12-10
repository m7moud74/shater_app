import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'typewriter_text.dart';

/// Rafiq the mascot with a speech bubble, matching the web client.
class RafiqBubble extends StatelessWidget {
  const RafiqBubble({
    super.key,
    required this.message,
    this.imageWidth = 180,
    this.typewriter = false,
    this.showImage = true,
    this.textColor = AppColors.blue,
    this.bubbleColor = AppColors.white,
  });

  final String message;
  final double imageWidth;
  final bool typewriter;
  final bool showImage;
  final Color textColor;
  final Color bubbleColor;

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      color: textColor,
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      height: 1.4,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: typewriter
              ? TypewriterText(message, style: textStyle)
              : Text(message, textAlign: TextAlign.center, style: textStyle),
        ),
        Transform.translate(
          offset: const Offset(0, -1),
          child: Transform.rotate(
            angle: 0.785398, // 45 degrees
            child: Container(width: 12, height: 12, color: bubbleColor),
          ),
        ),
        if (showImage) ...[
          const SizedBox(height: 6),
          Image.asset(
            'assets/images/rafiq.png',
            width: imageWidth,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ],
      ],
    );
  }
}
