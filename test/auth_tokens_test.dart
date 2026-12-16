import 'package:flutter_test/flutter_test.dart';
import 'package:shater_app/features/auth/domain/auth_tokens.dart';
import 'package:shater_app/features/auth/state/auth_state.dart';

void main() {
  group('AuthTokens.fromJson', () {
    test('parses tokens and timestamps returned by the auth endpoints', () {
      final tokens = AuthTokens.fromJson({
        'accessToken': 'access',
        'refreshToken': 'refresh',
        'accessTokenExpiresAt': '2030-01-01T10:00:00Z',
        'refreshTokenExpiresAt': '2030-01-08T10:00:00Z',
      });

      expect(tokens.accessToken, 'access');
      expect(tokens.refreshToken, 'refresh');
      expect(tokens.accessTokenExpiresAt.year, 2030);
      expect(
        tokens.refreshTokenExpiresAt.isAfter(tokens.accessTokenExpiresAt),
        isTrue,
      );
    });

    test('flags an expired refresh token', () {
      final tokens = AuthTokens.fromJson({
        'accessToken': 'access',
        'refreshToken': 'refresh',
        'accessTokenExpiresAt': '2020-01-01T10:00:00Z',
        'refreshTokenExpiresAt': '2020-01-02T10:00:00Z',
      });

      expect(tokens.isExpired, isTrue);
      expect(tokens.needsRefresh, isTrue);
    });

    test('falls back to empty strings for a malformed payload', () {
      final tokens = AuthTokens.fromJson(const {});

      expect(tokens.accessToken, isEmpty);
      expect(tokens.refreshToken, isEmpty);
    });

    test('parses the parent name returned by the auth endpoints', () {
      final tokens = AuthTokens.fromJson({
        'accessToken': 'access',
        'refreshToken': 'refresh',
        'accessTokenExpiresAt': '2030-01-01T10:00:00Z',
        'refreshTokenExpiresAt': '2030-01-08T10:00:00Z',
        'firstName': 'Mostafa',
        'lastName': 'Diab',
      });

      expect(tokens.hasParentName, isTrue);
      expect(tokens.firstName, 'Mostafa');
      expect(tokens.lastName, 'Diab');
    });
  });

  group('AuthState parent display name', () {
    final tokens = AuthTokens(
      accessToken: 'access',
      refreshToken: 'refresh',
      accessTokenExpiresAt: DateTime(2100),
      refreshTokenExpiresAt: DateTime(2100),
      firstName: 'Mostafa',
      lastName: 'Diab',
    );

    test('uses the full name for account labels and initials', () {
      final state = AuthState.authenticated(
        tokens: tokens,
        email: 'parent@example.com',
      );

      expect(state.fullName, 'Mostafa Diab');
      expect(state.accountLabel, 'Mostafa Diab');
      expect(state.preferredName, 'Mostafa');
      expect(state.initials, 'MD');
    });

    test('falls back to the email name when no name is stored', () {
      final state = AuthState.authenticated(
        tokens: AuthTokens(
          accessToken: 'access',
          refreshToken: 'refresh',
          accessTokenExpiresAt: DateTime(2100),
          refreshTokenExpiresAt: DateTime(2100),
        ),
        email: 'sara.ali@example.com',
      );

      expect(state.fullName, isNull);
      expect(state.accountLabel, 'Sara');
    });
  });
}
