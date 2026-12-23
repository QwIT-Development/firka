/// A logged-in account as the backend sees it.
class BackendSession {
  final String backendId;

  /// The [LoginPlatform] leaf the account is on, like `neptun/ELTE`
  final String platform;

  /// Unique across every backend, the account is stored under it
  final int accountKey;
  final int studentId;
  final String username;
  final String institution;

  /// Empty when the backend has none
  final String idToken;
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
  final int? tokenVersion;

  BackendSession({
    required this.backendId,
    required this.platform,
    required this.accountKey,
    required this.studentId,
    required this.username,
    required this.institution,
    this.idToken = '',
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    this.tokenVersion,
  });
}
