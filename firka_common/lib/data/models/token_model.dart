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

  /// See [BackendSession.legacyCacheSalt]
  bool legacyCacheSalt = false;

  /// Mixed into every cache key of the account
  @ignore
  int get cacheSalt =>
      legacyCacheSalt ? iss.hashCode : '$backendId:$iss'.hashCode;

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
      ..legacyCacheSalt = s.legacyCacheSalt
      ..updatedAtMs = DateTime.now().millisecondsSinceEpoch;
  }

  /// Rows from before platforms get theirs at startup, before any account
  /// is used
  BackendSession toSession() => BackendSession(
    backendId: backendId,
    platform: platform!,
    accountKey: key,
    studentId: studentId,
    username: username,
    institution: iss,
    idToken: idToken,
    accessToken: accessToken,
    refreshToken: refreshToken,
    expiresAt: expiryDate,
    tokenVersion: tokenVersion,
    legacyCacheSalt: legacyCacheSalt,
  );
}
