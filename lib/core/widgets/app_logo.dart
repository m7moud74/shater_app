import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 36, this.light = false});

  final double height;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      light ? 'assets/images/logo_light.png' : 'assets/images/logo.png',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}
