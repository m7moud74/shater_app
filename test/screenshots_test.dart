import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shater_app/core/network/api_client.dart';
import 'package:shater_app/core/storage/token_store.dart';
import 'package:shater_app/core/theme/app_theme.dart';
import 'package:shater_app/features/auth/data/auth_repository.dart';
import 'package:shater_app/features/auth/domain/auth_tokens.dart';
import 'package:shater_app/features/auth/presentation/forgot_password_screen.dart';
import 'package:shater_app/features/auth/presentation/login_screen.dart';
import 'package:shater_app/features/auth/presentation/reset_password_screen.dart';
import 'package:shater_app/features/auth/presentation/signup_screen.dart';
import 'package:shater_app/features/auth/state/auth_bloc.dart';
import 'package:shater_app/features/auth/state/auth_state.dart';
import 'package:shater_app/features/consent/presentation/parental_consent_screen.dart';
import 'package:shater_app/features/dashboard/presentation/child_created_screen.dart';
import 'package:shater_app/features/dashboard/presentation/create_child_screen.dart';
import 'package:shater_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:shater_app/features/home/presentation/home_screen.dart';
import 'package:shater_app/features/parent/data/parent_repository.dart';
import 'package:shater_app/features/parent/domain/parent_models.dart';
import 'package:shater_app/features/parent/state/parent_bloc.dart';

/// Regenerates the README screenshots:
///
///   flutter test test/screenshots_test.dart --update-goldens
///
/// The PNGs are written to `docs/screenshots/`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadBrandFonts);

  testWidgets('home screenshot', (tester) async {
    await _capture(tester, const HomeScreen(), 'home');
  });

  testWidgets('home mobile screenshot', (tester) async {
    await _capture(
      tester,
      const HomeScreen(),
      'home-mobile',
      size: const Size(390, 844),
    );
  });

  testWidgets('login screenshot', (tester) async {
    await _capture(tester, const LoginScreen(), 'login');
  });

  testWidgets('login mobile screenshot', (tester) async {
    await _capture(
      tester,
      const LoginScreen(),
      'login-mobile',
      size: const Size(390, 844),
    );
  });

  testWidgets('signup screenshot', (tester) async {
    await _capture(tester, const SignupScreen(), 'signup');
  });

  testWidgets('forgot password screenshot', (tester) async {
    await _capture(tester, const ForgotPasswordScreen(), 'forgot-password');
  });

  testWidgets('reset password screenshot', (tester) async {
    await _capture(
      tester,
      const ResetPasswordScreen(initialEmail: 'parent@example.com'),
      'reset-password',
    );
  });

  testWidgets('parental consent screenshot', (tester) async {
    final parent = ParentBloc(_DemoParentRepository());
    addTearDown(parent.close);

    await _capture(
      tester,
      const ParentalConsentScreen(),
      'parental-consent',
      providers: [BlocProvider<ParentBloc>.value(value: parent)],
      settle: true,
    );
  });

  testWidgets('dashboard screenshot', (tester) async {
    final api = ApiClient(baseUrl: 'http://localhost');
    final auth = _demoAuth(api);
    final parent = ParentBloc(_DemoParentRepository());
    addTearDown(auth.close);
    addTearDown(parent.close);

    await _capture(
      tester,
      const DashboardScreen(),
      'dashboard',
      providers: [
        BlocProvider<AuthBloc>.value(value: auth),
        BlocProvider<ParentBloc>.value(value: parent),
      ],
      settle: true,
    );
  });

  testWidgets('create child screenshot', (tester) async {
    final parent = ParentBloc(_DemoParentRepository());
    addTearDown(parent.close);

    await _capture(
      tester,
      CreateChildScreen(today: DateTime(2026, 12, 11)),
      'create-child',
      providers: [BlocProvider<ParentBloc>.value(value: parent)],
      size: const Size(1280, 940),
    );
  });

  testWidgets('child created screenshot', (tester) async {
    await _capture(
      tester,
      const ChildCreatedScreen(name: 'Malak'),
      'child-created',
      size: const Size(1280, 900),
    );
  });

  testWidgets('dashboard mobile screenshot', (tester) async {
    final api = ApiClient(baseUrl: 'http://localhost');
    final auth = _demoAuth(api);
    final parent = ParentBloc(_DemoParentRepository());
    addTearDown(auth.close);
    addTearDown(parent.close);

    await _capture(
      tester,
      const DashboardScreen(),
      'dashboard-mobile',
      providers: [
        BlocProvider<AuthBloc>.value(value: auth),
        BlocProvider<ParentBloc>.value(value: parent),
      ],
      size: const Size(390, 844),
      settle: true,
    );
  });

  testWidgets('dashboard mobile menu screenshot', (tester) async {
    final api = ApiClient(baseUrl: 'http://localhost');
    final auth = _demoAuth(api);
    final parent = ParentBloc(_DemoParentRepository());
    addTearDown(auth.close);
    addTearDown(parent.close);

    await _capture(
      tester,
      const DashboardScreen(),
      'dashboard-mobile-menu',
      providers: [
        BlocProvider<AuthBloc>.value(value: auth),
        BlocProvider<ParentBloc>.value(value: parent),
      ],
      size: const Size(390, 844),
      settle: true,
      interact: (tester) async {
        await tester.dragFrom(const Offset(0, 420), const Offset(300, 0));
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('create child mobile screenshot', (tester) async {
    final parent = ParentBloc(_DemoParentRepository());
    addTearDown(parent.close);

    await _capture(
      tester,
      CreateChildScreen(today: DateTime(2026, 12, 11)),
      'create-child-mobile',
      providers: [BlocProvider<ParentBloc>.value(value: parent)],
      size: const Size(390, 844),
    );
  });

  testWidgets('child created mobile screenshot', (tester) async {
    await _capture(
      tester,
      const ChildCreatedScreen(name: 'Malak'),
      'child-created-mobile',
      size: const Size(390, 844),
    );
  });
}

AuthBloc _demoAuth(ApiClient api) {
  return AuthBloc(
    api,
    AuthRepository(api),
    TokenStore(),
    initialState: AuthState.authenticated(
      tokens: AuthTokens(
        accessToken: 'demo-access-token',
        refreshToken: 'demo-refresh-token',
        accessTokenExpiresAt: DateTime(2100),
        refreshTokenExpiresAt: DateTime(2100),
        firstName: 'Mostafa',
        lastName: 'Diab',
      ),
      email: 'parent@example.com',
    ),
  );
}

class _DemoParentRepository extends ParentRepository {
  _DemoParentRepository() : super(ApiClient(baseUrl: 'http://localhost'));

  @override
  Future<ApprovalContent> getApprovalContent() async {
    return const ApprovalContent(
      id: 'content-1',
      title: 'Parental Consent',
      description:
          'Before your child starts learning with Rafiq, please review how '
          'Shater collects and protects their data.',
      sections: [
        ApprovalSection(
          heading: 'Information We Collect',
          text:
              'Only a nickname, birth month and learning progress. We never ask '
              'for a real name, photo, address or phone number.',
        ),
        ApprovalSection(
          heading: 'How We Use It',
          text:
              'Progress data helps Rafiq choose the next lesson and lets you '
              'follow your child\'s learning journey.',
        ),
        ApprovalSection(
          heading: 'Your Control',
          text:
              'You can review, export or delete your child\'s data at any time '
              'from your parent dashboard.',
        ),
      ],
      version: 'v1.0',
    );
  }

  @override
  Future<List<ChildProfile>> getChildren() async {
    return [
      ChildProfile(
        id: 'child-1',
        nickname: 'Adam',
        birthdate: DateTime(2016, 4, 12),
      ),
      ChildProfile(
        id: 'child-2',
        nickname: 'Lina',
        birthdate: DateTime(2018, 9, 3),
      ),
    ];
  }
}

Future<void> _loadBrandFonts() async {
  final loader = FontLoader('IBM Plex Sans');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'Italic']) {
    final bytes = File('assets/fonts/IBMPlexSans-$weight.ttf')
        .readAsBytesSync();
    loader.addFont(
      Future<ByteData>.value(ByteData.sublistView(Uint8List.fromList(bytes))),
    );
  }
  await loader.load();

  await _loadMaterialIcons();
}

Future<void> _loadMaterialIcons() async {
  // `flutter test` does not register the Material Icons font, so load the copy
  // bundled with the running Flutter SDK.
  const relative =
      'bin/cache/artifacts/material_fonts/materialicons-regular.otf';

  File? font;
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final candidate = File('$flutterRoot/$relative');
    if (candidate.existsSync()) font = candidate;
  }
  if (font == null) {
    var directory = File(Platform.resolvedExecutable).parent;
    for (var i = 0; i < 8; i++) {
      final candidate = File('${directory.path}/$relative');
      if (candidate.existsSync()) {
        font = candidate;
        break;
      }
      directory = directory.parent;
    }
  }
  if (font == null) return;

  final loader = FontLoader('MaterialIcons')
    ..addFont(
      Future<ByteData>.value(ByteData.sublistView(font.readAsBytesSync())),
    );
  await loader.load();
}

Future<void> _capture(
  WidgetTester tester,
  Widget screen,
  String name, {
  Size size = const Size(1440, 900),
  List<BlocProvider<dynamic>> providers = const [],
  bool settle = false,
  Future<void> Function(WidgetTester tester)? interact,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final app = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    home: screen,
  );

  await tester.pumpWidget(
    providers.isEmpty
        ? app
        : MultiBlocProvider(providers: providers, child: app),
  );

  // Let the real image decoders run before capturing the frame.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 350)),
  );

  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // Let the typewriter intro finish typing before capturing.
    await tester.pump(const Duration(seconds: 3));
  }

  if (interact != null) {
    await interact(tester);
  }

  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../docs/screenshots/$name.png'),
  );

  // Unmount the screen and let any one-shot typewriter pause timer fire so the
  // test leaves no pending timers behind.
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 2));
}
