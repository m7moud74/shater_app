import 'package:flutter_test/flutter_test.dart';
import 'package:shater_app/features/auth/domain/auth_tokens.dart';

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
  });
}
