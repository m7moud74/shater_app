import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_store.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/state/auth_controller.dart';
import 'features/parent/data/parent_repository.dart';
import 'features/parent/state/parent_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStore = TokenStore();
  final apiClient = ApiClient(baseUrl: AppConfig.apiBaseUrl);
  final authRepository = AuthRepository(apiClient);
  final authController = AuthController(apiClient, authRepository, tokenStore);
  final parentController = ParentController(ParentRepository(apiClient));

  await authController.initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        Provider<TokenStore>.value(value: tokenStore),
        Provider<AuthRepository>.value(value: authRepository),
        ChangeNotifierProvider<AuthController>.value(value: authController),
        ChangeNotifierProvider<ParentController>.value(value: parentController),
      ],
      child: ShaterApp(auth: authController),
    ),
  );
}
