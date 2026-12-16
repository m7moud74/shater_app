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

  String? get firstName => tokens?.firstName;

  String? get lastName => tokens?.lastName;

  /// Full parent name returned by the auth endpoints, when available.
  String? get fullName {
    final parts = [
      firstName?.trim() ?? '',
      lastName?.trim() ?? '',
    ].where((part) => part.isNotEmpty).toList();
    return parts.isEmpty ? null : parts.join(' ');
  }

  /// Short name used in greetings: first name, then the email local part.
  String get preferredName {
    final first = firstName?.trim();
    if (first != null && first.isNotEmpty) return first;
    return _nameFromEmail(email) ?? 'Parent';
  }

  /// Label shown in account chips, sidebar and settings.
  String get accountLabel => fullName ?? _nameFromEmail(email) ?? 'Parent';

  String get initials {
    final first = firstName?.trim() ?? '';
    final last = lastName?.trim() ?? '';
    if (first.isNotEmpty && last.isNotEmpty) {
      return '${first[0]}${last[0]}'.toUpperCase();
    }
    final single = first.isNotEmpty ? first : last;
    if (single.isNotEmpty) {
      return single.substring(0, single.length >= 2 ? 2 : 1).toUpperCase();
    }
    return _initialsFromEmail(email);
  }

  @override
  List<Object?> get props => [status, tokens, email];
}

String? _nameFromEmail(String? email) {
  final trimmed = email?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  final local = trimmed.split('@').first;
  final first = local.split(RegExp(r'[._-]')).first;
  if (first.isEmpty) return null;
  return first[0].toUpperCase() + first.substring(1);
}

String _initialsFromEmail(String? email) {
  final trimmed = email?.trim() ?? '';
  if (trimmed.isEmpty) return 'S';
  final local = trimmed.split('@').first;
  final parts = local
      .split(RegExp(r'[._-]'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'S';
  if (parts.length == 1) {
    final part = parts.first;
    return part.substring(0, part.length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}
