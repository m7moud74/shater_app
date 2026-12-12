import 'dart:async';

/// Inputs understood by [AuthBloc].
sealed class AuthEvent {
  const AuthEvent();
}

/// Restores the persisted session on app start.
class AuthStarted extends AuthEvent {
  const AuthStarted(this.completer);

  final Completer<void> completer;
}

class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({
    required this.email,
    required this.password,
    required this.persist,
    required this.completer,
  });

  final String email;
  final String password;
  final bool persist;
  final Completer<void> completer;
}

class AuthEmailVerificationRequested extends AuthEvent {
  const AuthEmailVerificationRequested({
    required this.email,
    required this.otp,
    required this.completer,
  });

  final String email;
  final String otp;
  final Completer<void> completer;
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested(this.completer);

  final Completer<void> completer;
}

/// Raised by the API client when the access token needs a refresh.
class AuthRefreshRequested extends AuthEvent {
  const AuthRefreshRequested(this.completer);

  final Completer<bool> completer;
}

/// Drops the session after the API refused to refresh it.
class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}
