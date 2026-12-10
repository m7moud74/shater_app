import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shater_app/core/network/api_client.dart';
import 'package:shater_app/core/storage/token_store.dart';
import 'package:shater_app/features/auth/data/auth_repository.dart';
import 'package:shater_app/features/auth/presentation/login_screen.dart';
import 'package:shater_app/features/auth/presentation/signup_screen.dart';
import 'package:shater_app/features/auth/state/auth_controller.dart';
import 'package:shater_app/features/consent/presentation/parental_consent_screen.dart';
import 'package:shater_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:shater_app/features/home/presentation/home_screen.dart';
import 'package:shater_app/features/parent/data/parent_repository.dart';
import 'package:shater_app/features/parent/domain/parent_models.dart';
import 'package:shater_app/features/parent/state/parent_controller.dart';

class _FakeParentRepository extends ParentRepository {
  _FakeParentRepository() : super(ApiClient(baseUrl: 'http://localhost'));

  @override
  Future<ApprovalContent> getApprovalContent() async {
    return const ApprovalContent(
      id: 'content-1',
      title: 'Parental Consent',
      description: 'How Shater protects your child.',
      sections: [
        ApprovalSection(
          heading: 'Information We Collect',
          text: 'Nickname and birth month only.',
        ),
      ],
      version: 'v1',
    );
  }

  @override
  Future<List<ChildProfile>> getChildren() async {
    return const [ChildProfile(id: 'child-1', nickname: 'Adam')];
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(1440, 900),
  List<ChangeNotifierProvider<ChangeNotifier>> providers = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final app = MaterialApp(theme: ThemeData(useMaterial3: true), home: child);

  await tester.pumpWidget(
    providers.isEmpty ? app : MultiProvider(providers: providers, child: app),
  );
  await tester.pump();
}

void main() {
  testWidgets('home renders wide and compact layouts', (tester) async {
    await _pump(tester, const HomeScreen());
    expect(find.text('Start Learning'), findsWidgets);
    expect(find.text('Why Shater?'.toUpperCase()), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
  });

  testWidgets('login renders the split layout without overflow', (
    tester,
  ) async {
    await _pump(tester, const LoginScreen());
    expect(find.text('Welcome Back To Shater!'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
  });

  testWidgets('signup shows the terms error only after submitting', (
    tester,
  ) async {
    await _pump(tester, const SignupScreen());
    expect(find.text('Start your coding journey!'), findsOneWidget);
    expect(find.text('You must accept the terms to continue.'), findsNothing);

    final submit = find.widgetWithText(FilledButton, 'Sign Up');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('You must accept the terms to continue.'), findsOneWidget);
  });

  testWidgets('consent renders the server document and gates the button', (
    tester,
  ) async {
    final parent = ParentController(_FakeParentRepository());
    addTearDown(parent.dispose);

    await _pump(
      tester,
      const ParentalConsentScreen(),
      providers: [
        ChangeNotifierProvider<ParentController>.value(value: parent),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Parental Consent Required'), findsOneWidget);
    expect(find.text('Information We Collect'), findsOneWidget);

    final submit = find.widgetWithText(FilledButton, 'Agree & Continue');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
  });

  testWidgets('dashboard renders children from the parent API', (tester) async {
    final api = ApiClient(baseUrl: 'http://localhost');
    final auth = AuthController(api, AuthRepository(api), TokenStore());
    final parent = ParentController(_FakeParentRepository());

    addTearDown(auth.dispose);
    addTearDown(parent.dispose);

    await _pump(
      tester,
      const DashboardScreen(),
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<ParentController>.value(value: parent),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.text('Adam'), findsOneWidget);
    expect(find.text('Parent dashboard'), findsOneWidget);
  });
}
