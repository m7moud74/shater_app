import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_store.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/state/auth_bloc.dart';
import 'features/parent/data/parent_repository.dart';
import 'features/parent/state/parent_bloc.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStore = TokenStore();
  final apiClient = ApiClient(baseUrl: AppConfig.apiBaseUrl);
  final authRepository = AuthRepository(apiClient);
  final authBloc = AuthBloc(apiClient, authRepository, tokenStore);
  final parentBloc = ParentBloc(ParentRepository(apiClient));

  await authBloc.initialize();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<ParentBloc>.value(value: parentBloc),
      ],
      child: ShaterApp(auth: authBloc),
    ),
  );
}
