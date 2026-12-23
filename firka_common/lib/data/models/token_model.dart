import 'package:firka_api/firka_api.dart';
import 'package:isar_community/isar.dart';

part 'token_model.g.dart';

@collection
class TokenModel {
  late Id key; // Custom unique student identifier with "G0" removed
  late int studentId;
  late String username; // Custom unique student identifier
  late String iss; // Institution id for student
  late String idToken; // Unique identifier for the token if needed
  late String accessToken; // The main auth token
  late String refreshToken; // Token used to refresh the access token
  late DateTime expiryDate;
  int? tokenVersion;
  int? updatedAtMs;

  /// [SchoolBackend.id] of the backend the account belongs to
  late String backendId;

  /// The [LoginPlatform] leaf the account was created on. Null on rows saved
  /// before platforms existed.
  String? platform;

  /// Mixed into every cache key of the account. KRÉTA accounts keep the salt
  /// they had before other backends existed.
  @ignore
  int get cacheSalt =>
      backendId == 'kreta' ? iss.hashCode : '$backendId:$iss'.hashCode;

  TokenModel();

  factory TokenModel.fromSession(BackendSession s) {
    return TokenModel()
      ..backendId = s.backendId
      ..platform = s.platform
      ..key = s.accountKey
      ..studentId = s.studentId
      ..username = s.username
      ..iss = s.institution
      ..idToken = s.idToken
      ..accessToken = s.accessToken
      ..refreshToken = s.refreshToken
      ..expiryDate = s.expiresAt
      ..tokenVersion = s.tokenVersion
      ..updatedAtMs = DateTime.now().millisecondsSinceEpoch;
  }

  /// Every row without a [platform] predates platforms, when KRÉTA was the
  /// only backend, until the one-time fill reaches it.
  BackendSession toSession() => BackendSession(
    backendId: backendId,
    platform: platform ?? (backendId == 'kreta' ? 'kreta_student' : platform!),
    accountKey: key,
    studentId: studentId,
    username: username,
    institution: iss,
    idToken: idToken,
    accessToken: accessToken,
    refreshToken: refreshToken,
    expiresAt: expiryDate,
    tokenVersion: tokenVersion,
  );
}
