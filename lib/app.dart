import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/state/auth_bloc.dart';
import 'router/app_router.dart';

class ShaterApp extends StatefulWidget {
  const ShaterApp({super.key, required this.auth});

  final AuthBloc auth;

  @override
  State<ShaterApp> createState() => _ShaterAppState();
}

class _ShaterAppState extends State<ShaterApp> {
  late final _refresh = GoRouterRefreshStream(widget.auth.stream);
  late final _router = buildRouter(widget.auth, refreshListenable: _refresh);

  @override
  void dispose() {
    _router.dispose();
    _refresh.dispose();
    super.dispose();
  }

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
