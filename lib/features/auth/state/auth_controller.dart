import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_store.dart';
import '../data/auth_repository.dart';
import '../domain/auth_tokens.dart';

enum AuthStatus { unknown, guest, authenticated }

/// Owns the session and exposes the auth use cases to the UI.
class AuthController extends ChangeNotifier {
  AuthController(this._api, this._repository, this._store) {
    _api.tokenProvider = () => _tokens?.accessToken;
    _api.refreshHandler = _refreshSession;
    _api.onUnauthorized = () => _clearSession();
  }

  final ApiClient _api;
  final AuthRepository _repository;
  final TokenStore _store;

  AuthStatus _status = AuthStatus.unknown;
  AuthTokens? _tokens;
  String? _email;
  bool _persist = true;

  AuthStatus get status => _status;

  AuthTokens? get tokens => _tokens;

  String? get email => _email;

  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _tokens != null;

  Future<void> initialize() async {
    try {
      final stored = await _store.read();
      if (stored == null || stored.isExpired) {
        await _store.clear();
        _status = AuthStatus.guest;
      } else {
        _tokens = stored;
        _email = await _store.readEmail();
        _status = AuthStatus.authenticated;
        if (stored.needsRefresh) {
          await _refreshSession();
        }
      }
    } catch (_) {
      _status = AuthStatus.guest;
    }
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
    bool persist = true,
  }) async {
    final tokens = await _repository.login(
      email: email.trim(),
      password: password,
    );
    await _setSession(tokens, email.trim(), persist: persist);
  }

  Future<void> verifyEmail({required String email, required String otp}) async {
    final tokens = await _repository.verifyEmail(
      email: email.trim(),
      otp: otp.trim(),
    );
    await _setSession(tokens, email.trim());
  }

  Future<String> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String confirmPassword,
  }) {
    return _repository.register(
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      email: email.trim(),
      password: password,
      confirmPassword: confirmPassword,
    );
  }

  Future<void> forgotPassword(String email) {
    return _repository.forgotPassword(email.trim());
  }

  Future<void> resendPasswordReset(String email) {
    return _repository.resendPasswordReset(email.trim());
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) {
    return _repository.resetPassword(
      email: email.trim(),
      token: token.trim(),
      newPassword: newPassword,
    );
  }

  Future<void> resendVerification(String email) {
    return _repository.resendVerification(email.trim());
  }

  Future<void> logout() async {
    final refreshToken = _tokens?.refreshToken;
    if (refreshToken != null) {
      try {
        await _repository.logout(refreshToken);
      } catch (_) {
        // Local logout must succeed even when the network is down.
      }
    }
    await _clearSession();
  }

  Future<bool> _refreshSession() async {
    final current = _tokens;
    if (current == null || current.isExpired) {
      await _clearSession();
      return false;
    }

    try {
      final refreshed = await _repository.refresh(current.refreshToken);
      await _setSession(refreshed, _email);
      return true;
    } catch (_) {
      await _clearSession();
      return false;
    }
  }

  Future<void> _setSession(
    AuthTokens tokens,
    String? email, {
    bool? persist,
  }) async {
    _tokens = tokens;
    _email = email ?? _email;
    _status = AuthStatus.authenticated;
    _persist = persist ?? _persist;
    if (_persist) {
      await _store.write(tokens, email: _email);
    }
    notifyListeners();
  }

  Future<void> _clearSession() async {
    _tokens = null;
    _status = AuthStatus.guest;
    await _store.clear();
    notifyListeners();
  }
}
