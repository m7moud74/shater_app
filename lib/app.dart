import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/state/auth_controller.dart';
import 'router/app_router.dart';

class ShaterApp extends StatefulWidget {
  const ShaterApp({super.key, required this.auth});

  final AuthController auth;

  @override
  State<ShaterApp> createState() => _ShaterAppState();
}

class _ShaterAppState extends State<ShaterApp> {
  late final _router = buildRouter(widget.auth);

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Shater',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
    );
  }
}
