import 'package:equatable/equatable.dart';

import '../domain/auth_tokens.dart';

enum AuthStatus { unknown, guest, authenticated }

/// Immutable snapshot of the signed-in session.
class AuthState extends Equatable {
  const AuthState._({required this.status, this.tokens, this.email});

  const AuthState.unknown() : this._(status: AuthStatus.unknown);

  const AuthState.guest() : this._(status: AuthStatus.guest);

  const AuthState.authenticated({required AuthTokens tokens, String? email})
    : this._(status: AuthStatus.authenticated, tokens: tokens, email: email);

  final AuthStatus status;

  final AuthTokens? tokens;

  final String? email;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && tokens != null;

  @override
  List<Object?> get props => [status, tokens, email];
}
