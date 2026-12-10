import '../../../core/network/api_client.dart';
import '../domain/auth_tokens.dart';

/// Raw calls to `/api/auth/*`. Errors bubble up as `ApiException`.
class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  Future<AuthTokens> login({
    required String email,
    required String password,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'email': email, 'password': password},
      noAuth: true,
      noRefresh: true,
    );
    return AuthTokens.fromJson(response.data ?? const {});
  }

  Future<AuthTokens> verifyEmail({
    required String email,
    required String otp,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      '/api/auth/verify-email',
      data: {'email': email, 'otp': otp},
      noAuth: true,
      noRefresh: true,
    );
    return AuthTokens.fromJson(response.data ?? const {});
  }

  Future<String> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      '/api/auth/register',
      data: {
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
        'confirmPassword': confirmPassword,
      },
      noAuth: true,
      noRefresh: true,
    );
    return response.data?['message']?.toString() ??
        'Registration successful. Check your email for the verification code.';
  }

  Future<AuthTokens> refresh(String refreshToken) async {
    final response = await _api.post<Map<String, dynamic>>(
      '/api/auth/refresh',
      data: {'refreshToken': refreshToken},
      noAuth: true,
      noRefresh: true,
    );
    return AuthTokens.fromJson(response.data ?? const {});
  }

  Future<void> logout(String refreshToken) async {
    await _api.post<void>(
      '/api/auth/logout',
      data: {'refreshToken': refreshToken},
      noRefresh: true,
    );
  }

  Future<void> forgotPassword(String email) async {
    await _api.post<void>(
      '/api/auth/forgot-password',
      data: {'email': email},
      noAuth: true,
      noRefresh: true,
    );
  }

  Future<void> resendPasswordReset(String email) async {
    await _api.post<void>(
      '/api/auth/resend-password-reset',
      data: {'email': email},
      noAuth: true,
      noRefresh: true,
    );
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    await _api.post<void>(
      '/api/auth/reset-password',
      data: {'email': email, 'token': token, 'newPassword': newPassword},
      noAuth: true,
      noRefresh: true,
    );
  }

  /// Placeholder for the not-yet-implemented resend-verification endpoint.
  /// The UI degrades gracefully while the backend catches up.
  Future<void> resendVerification(String email) async {
    await _api.post<void>(
      '/api/auth/resend-verification',
      data: {'email': email},
      noAuth: true,
      noRefresh: true,
    );
  }
}
