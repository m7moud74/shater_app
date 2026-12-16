/// Token payload returned by `/api/auth/login`, `/verify-email` and `/refresh`.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresAt,
    required this.refreshTokenExpiresAt,
    this.firstName,
    this.lastName,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessTokenExpiresAt;
  final DateTime refreshTokenExpiresAt;
  final String? firstName;
  final String? lastName;

  bool get hasParentName =>
      (firstName?.trim().isNotEmpty ?? false) ||
      (lastName?.trim().isNotEmpty ?? false);

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    DateTime parse(String key) {
      final value = json[key];
      if (value is String) {
        return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
      }
      return DateTime.now();
    }

    return AuthTokens(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      accessTokenExpiresAt: parse('accessTokenExpiresAt'),
      refreshTokenExpiresAt: parse('refreshTokenExpiresAt'),
      firstName: json['firstName']?.toString(),
      lastName: json['lastName']?.toString(),
    );
  }

  bool get isExpired => refreshTokenExpiresAt.isBefore(DateTime.now());

  bool get needsRefresh => accessTokenExpiresAt.isBefore(
    DateTime.now().add(const Duration(seconds: 30)),
  );
}
