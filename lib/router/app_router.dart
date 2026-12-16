import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/reset_password_screen.dart';
import '../features/auth/presentation/signup_screen.dart';
import '../features/auth/presentation/verify_email_screen.dart';
import '../features/auth/state/auth_bloc.dart';
import '../features/consent/presentation/parental_consent_screen.dart';
import '../features/dashboard/presentation/child_created_screen.dart';
import '../features/dashboard/presentation/create_child_screen.dart';
import '../features/dashboard/presentation/dashboard_info_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/dashboard/presentation/dashboard_shell.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/home/presentation/info_screen.dart';
import '../features/parent/domain/parent_models.dart';
import '../features/parent/state/parent_bloc.dart';

GoRouter buildRouter(AuthBloc auth, {Listenable? refreshListenable}) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final loggedIn = auth.state.isAuthenticated;
      final isProtected =
          location.startsWith('/dashboard') || location == '/parental-consent';

      if (isProtected && !loggedIn) return '/login';
      if (loggedIn && (location == '/login' || location == '/signup')) {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            LoginScreen(initialEmail: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (context, state) =>
            VerifyEmailScreen(initialEmail: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => ResetPasswordScreen(
          initialEmail: state.uri.queryParameters['email'],
          initialCode:
              state.uri.queryParameters['code'] ??
              state.uri.queryParameters['otp'] ??
              state.uri.queryParameters['token'],
        ),
      ),
      GoRoute(
        path: '/parental-consent',
        builder: (context, state) => const ParentalConsentScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/dashboard/children',
        builder: (context, state) =>
            const DashboardScreen(tab: DashboardTab.children),
      ),
      GoRoute(
        path: '/dashboard/children/new',
        builder: (context, state) => const CreateChildScreen(),
      ),
      GoRoute(
        path: '/dashboard/children/created',
        builder: (context, state) => ChildCreatedScreen(
          name: state.uri.queryParameters['name'] ?? 'Your child',
        ),
      ),
      GoRoute(
        path: '/dashboard/children/:childId/edit',
        redirect: (context, state) {
          if (state.extra is ChildProfile) return null;
          final childId = state.pathParameters['childId'];
          final children = context.read<ParentBloc>().state.children;
          for (final child in children) {
            if (child.id == childId) return null;
          }
          return '/dashboard';
        },
        builder: (context, state) {
          final extra = state.extra;
          if (extra is ChildProfile) {
            return CreateChildScreen(initial: extra);
          }
          final childId = state.pathParameters['childId'];
          final children = context.read<ParentBloc>().state.children;
          for (final child in children) {
            if (child.id == childId) {
              return CreateChildScreen(initial: child);
            }
          }
          return const CreateChildScreen();
        },
      ),
      GoRoute(
        path: '/dashboard/learning',
        builder: (context, state) => const DashboardInfoScreen(
          tab: DashboardTab.learning,
          title: 'Learning Progress',
          icon: Icons.insights_rounded,
          body:
              'Detailed progress charts, lesson history and weekly reports '
              'will appear here as soon as the learning app is connected. Your '
              'child profiles are already saved safely on the Shater servers.',
        ),
      ),
      GoRoute(
        path: '/dashboard/subscription',
        builder: (context, state) => const DashboardInfoScreen(
          tab: DashboardTab.subscription,
          title: 'Subscription',
          icon: Icons.workspace_premium_outlined,
          body:
              'You are on the Free Plan. Every parent account can create up to '
              'three child profiles and review the parental consent document. '
              'Paid learning plans are not available yet.',
        ),
      ),
      GoRoute(
        path: '/dashboard/settings',
        builder: (context, state) => const DashboardInfoScreen(
          tab: DashboardTab.settings,
          title: 'Settings',
          icon: Icons.settings_outlined,
          showLogout: true,
          body:
              'Account settings are limited to the parent email and the child '
              'profiles. Password changes are handled through the reset-password '
              'flow, and data export or deletion is available through parent '
              'support.',
        ),
      ),
      GoRoute(
        path: '/privacy-policy',
        builder: (context, state) => const InfoScreen(
          title: 'Privacy Policy',
          body:
              'Shater only stores the information needed to run the learning '
              'experience: a parent email, a child nickname and birth month, and '
              'learning progress. Parents can request an export or deletion at '
              'any time by contacting shaterEdu@gmail.com.',
        ),
      ),
      GoRoute(
        path: '/terms-of-service',
        builder: (context, state) => const InfoScreen(
          title: 'Terms of Service',
          body:
              'Shater is a learning platform for children used under the '
              'supervision of a parent or legal guardian. Accounts are personal '
              'and may not be shared. Abusive or automated use of the API is not '
              'permitted.',
        ),
      ),
      GoRoute(
        path: '/parent-help',
        builder: (context, state) => const InfoScreen(
          title: 'Parent Help',
          body:
              'Need help? Email shaterEdu@gmail.com and our team will get back '
              'to you. You can review or delete your child data from the parent '
              'dashboard at any time.',
        ),
      ),
    ],
    errorBuilder: (context, state) => const InfoScreen(
      title: 'Page not found',
      body: 'The page you are looking for does not exist.',
      showBackButton: true,
    ),
  );
}

/// Re-runs GoRouter's redirects whenever the auth bloc emits a new state.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
