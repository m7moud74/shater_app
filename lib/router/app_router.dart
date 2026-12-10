import 'package:go_router/go_router.dart';

import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/reset_password_screen.dart';
import '../features/auth/presentation/signup_screen.dart';
import '../features/auth/presentation/verify_email_screen.dart';
import '../features/auth/state/auth_controller.dart';
import '../features/consent/presentation/parental_consent_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/home/presentation/info_screen.dart';

GoRouter buildRouter(AuthController auth) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final loggedIn = auth.isAuthenticated;
      final isProtected =
          location == '/dashboard' || location == '/parental-consent';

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
          initialToken: state.uri.queryParameters['token'],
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
