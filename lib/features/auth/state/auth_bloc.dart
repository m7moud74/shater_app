import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_store.dart';
import '../data/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Owns the session and exposes the auth use cases to the UI.
///
/// Session changes flow through events so the state stays a single immutable
/// snapshot. The command methods below only wait for the matching event to
/// finish so forms can keep using `try/catch` and `await`.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._api, this._repository, this._store, {AuthState? initialState})
    : super(initialState ?? const AuthState.unknown()) {
    _api.tokenProvider = () => state.tokens?.accessToken;
    _api.refreshHandler = _refreshSession;
    _api.onUnauthorized = _expireSession;

    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthEmailVerificationRequested>(_onEmailVerificationRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthRefreshRequested>(_onRefreshRequested);
    on<AuthSessionExpired>(_onSessionExpired);
  }

  final ApiClient _api;
  final AuthRepository _repository;
  final TokenStore _store;

  /// Mirrors the "Remember me" choice so refreshes do not silently persist a
  /// session the parent asked us not to store.
  bool _persist = true;

  Future<void> initialize() async {
    if (state.status != AuthStatus.unknown) return;
    final completer = Completer<void>();
    add(AuthStarted(completer));
    await completer.future;
  }

  Future<void> login({
    required String email,
    required String password,
    bool persist = true,
  }) async {
    final completer = Completer<void>();
    add(
      AuthLoginRequested(
        email: email.trim(),
        password: password,
        persist: persist,
        completer: completer,
      ),
    );
    await completer.future;
  }

  Future<void> verifyEmail({required String email, required String otp}) async {
    final completer = Completer<void>();
    add(
      AuthEmailVerificationRequested(
        email: email.trim(),
        otp: otp.trim(),
        completer: completer,
      ),
    );
    await completer.future;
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

  /// Verifies the emailed reset code and returns the single-use session token
  /// required by [resetPassword].
  Future<String> verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) {
    return _repository.verifyPasswordResetOtp(
      email: email.trim(),
      otp: otp.trim(),
    );
  }

  Future<void> resetPassword({
    required String email,
    required String resetSessionToken,
    required String newPassword,
    required String confirmPassword,
  }) {
    return _repository.resetPassword(
      email: email.trim(),
      resetSessionToken: resetSessionToken.trim(),
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
  }

  Future<void> resendVerification(String email) {
    return _repository.resendVerification(email.trim());
  }

  Future<void> logout() async {
    final completer = Completer<void>();
    add(AuthLogoutRequested(completer));
    await completer.future;
  }

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    try {
      final stored = await _store.read();
      if (stored == null || stored.isExpired) {
        await _store.clear();
        _emit(emit, const AuthState.guest());
        return;
      }

      _persist = true;
      final email = await _store.readEmail();
      _emit(emit, AuthState.authenticated(tokens: stored, email: email));

      if (stored.needsRefresh) {
        try {
          final refreshed = await _repository.refresh(stored.refreshToken);
          await _store.write(refreshed, email: email);
          _emit(emit, AuthState.authenticated(tokens: refreshed, email: email));
        } catch (_) {
          await _store.clear();
          _emit(emit, const AuthState.guest());
        }
      } else if (!stored.hasParentName) {
        // Sessions created before the API returned names fetch it quietly.
        try {
          final refreshed = await _repository.refresh(stored.refreshToken);
          await _store.write(refreshed, email: email);
          _emit(emit, AuthState.authenticated(tokens: refreshed, email: email));
        } catch (_) {
          // Keep the current session; the UI falls back to the email name.
        }
      }
    } catch (_) {
      _emit(emit, const AuthState.guest());
    } finally {
      if (!event.completer.isCompleted) event.completer.complete();
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      final tokens = await _repository.login(
        email: event.email,
        password: event.password,
      );
      _persist = event.persist;
      if (_persist) {
        await _store.write(tokens, email: event.email);
      }
      _emit(emit, AuthState.authenticated(tokens: tokens, email: event.email));
      event.completer.complete();
    } catch (error, stackTrace) {
      if (!event.completer.isCompleted) {
        event.completer.completeError(error, stackTrace);
      }
    }
  }

  Future<void> _onEmailVerificationRequested(
    AuthEmailVerificationRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      final tokens = await _repository.verifyEmail(
        email: event.email,
        otp: event.otp,
      );
      _persist = true;
      await _store.write(tokens, email: event.email);
      _emit(emit, AuthState.authenticated(tokens: tokens, email: event.email));
      event.completer.complete();
    } catch (error, stackTrace) {
      if (!event.completer.isCompleted) {
        event.completer.completeError(error, stackTrace);
      }
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    final refreshToken = state.tokens?.refreshToken;
    if (refreshToken != null) {
      try {
        await _repository.logout(refreshToken);
      } catch (_) {
        // Local logout must succeed even when the network is down.
      }
    }
    await _clearSession(emit);
    if (!event.completer.isCompleted) event.completer.complete();
  }

  Future<void> _onRefreshRequested(
    AuthRefreshRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state.tokens;
    if (current == null || current.isExpired) {
      await _clearSession(emit);
      if (!event.completer.isCompleted) event.completer.complete(false);
      return;
    }

    try {
      final refreshed = await _repository.refresh(current.refreshToken);
      if (_persist) {
        await _store.write(refreshed, email: state.email);
      }
      _emit(
        emit,
        AuthState.authenticated(tokens: refreshed, email: state.email),
      );
      if (!event.completer.isCompleted) event.completer.complete(true);
    } catch (_) {
      await _clearSession(emit);
      if (!event.completer.isCompleted) event.completer.complete(false);
    }
  }

  Future<void> _onSessionExpired(
    AuthSessionExpired event,
    Emitter<AuthState> emit,
  ) async {
    await _clearSession(emit);
  }

  Future<void> _clearSession(Emitter<AuthState> emit) async {
    _persist = true;
    try {
      await _store.clear();
    } catch (_) {
      // The in-memory session is still cleared below.
    }
    _emit(emit, const AuthState.guest());
  }

  Future<bool> _refreshSession() {
    if (isClosed) return Future<bool>.value(false);
    final completer = Completer<bool>();
    add(AuthRefreshRequested(completer));
    return completer.future;
  }

  void _expireSession() {
    if (!isClosed) add(const AuthSessionExpired());
  }

  void _emit(Emitter<AuthState> emit, AuthState next) {
    if (emit.isDone) return;
    emit(next);
  }
}
