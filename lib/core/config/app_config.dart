/// Build-time configuration.
///
/// Override the API host with:
///   flutter run --dart-define=SHATER_API=http://10.0.2.2:6200
///
/// `10.0.2.2` is how the Android emulator reaches the host machine.
abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'SHATER_API',
    defaultValue: 'https://shater.runasp.net',
  );

  static const String supportEmail = 'shaterEdu@gmail.com';

  /// Maximum number of child profiles enforced by the backend.
  static const int maxChildrenPerParent = 3;

  /// The frontend URL embedded in password-reset emails. Kept here only for
  /// display; the actual value is configured on the API side.
  static const String resetPasswordPath = '/reset-password';
}
