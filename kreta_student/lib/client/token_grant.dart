import 'package:dio/dio.dart';
import 'package:kreta_common/kreta_common.dart';
import 'package:kreta_student/client/kreta_host.dart';
import 'package:kreta_student/consts.dart';
import 'package:kreta_student/data/models/token_model.dart';

Future<TokenGrantResponse> getAccessToken(String code) async {
  final headers = <String, String>{
    "content-type": "application/x-www-form-urlencoded; charset=UTF-8",
    "accept": "*/*",
    "user-agent": kretaHost.userAgent,
  };

  final formData = <String, String>{
    "code": code,
    "code_verifier": KretaLoginEndpoints.codeVerifier,
    "redirect_uri":
        "https://mobil.e-kreta.hu/ellenorzo-student/prod/oauthredirect",
    "client_id": Constants.clientId,
    "grant_type": "authorization_code",
  };

  try {
    final response = await kretaHost.dio.post(
      kretaHost.rewriteUrl(KretaEndpoints.tokenGrantUrl),
      options: Options(headers: headers),
      data: formData,
    );

    switch (response.statusCode) {
      case 200:
        return TokenGrantResponse.fromJson(response.data);
      case 401:
        throw Exception("Invalid grant");
      default:
        throw Exception(
          "Failed to get access token, response code: ${response.statusCode}",
        );
    }
  } catch (e) {
    rethrow;
  }
}

const _tokenRefreshRetryDelays = [1000, 3000, 5000];

Future<TokenGrantResponse> extendToken(TokenModel model) async {
  kretaHost.logger.info(
    "Extending token for user: ${model.username}, institute: ${model.iss}",
  );

  final headers = <String, String>{
    "content-type": "application/x-www-form-urlencoded; charset=UTF-8",
    "accept": "*/*",
    "user-agent": kretaHost.userAgent,
  };

  final formData = <String, String>{
    "institute_code": model.iss,
    "refresh_token": model.refreshToken,
    "grant_type": "refresh_token",
    "client_id": Constants.clientId,
  };

  Exception? lastError;

  for (int attempt = 0; attempt <= _tokenRefreshRetryDelays.length; attempt++) {
    try {
      if (attempt > 0) {
        final delay = _tokenRefreshRetryDelays[attempt - 1];
        kretaHost.logger.info(
          "Token refresh attempt ${attempt + 1}, waiting ${delay}ms...",
        );
        await Future.delayed(Duration(milliseconds: delay));
      }

      final response = await kretaHost.dio.post(
        kretaHost.rewriteUrl(KretaEndpoints.tokenGrantUrl),
        options: Options(headers: headers),
        data: formData,
      );

      switch (response.statusCode) {
        case 200:
          kretaHost.logger.info(
            "Token extended successfully for user: ${model.username}",
          );
          return TokenGrantResponse.fromJson(response.data);
        case 400:
        case 401:
          kretaHost.logger.warning(
            "Token refresh failed (${response.statusCode}) - refresh token invalid for user: ${model.username}",
          );
          throw response.statusCode == 400
              ? TokenExpiredException()
              : InvalidGrantException();
        default:
          kretaHost.logger.warning(
            "Token refresh failed (${response.statusCode}) for user: ${model.username}, attempt ${attempt + 1}",
          );
          lastError = Exception(
            "Failed to get access token, response code: ${response.statusCode}",
          );
          // Continue to retry for network errors
          continue;
      }
    } on TokenExpiredException {
      rethrow;
    } on InvalidGrantException {
      rethrow;
    } on DioException catch (e) {
      kretaHost.logger.warning(
        "Token refresh network error for user: ${model.username}, attempt ${attempt + 1}: $e",
      );
      lastError = e;
      continue;
    } catch (e) {
      kretaHost.logger.severe(
        "Token refresh exception for user: ${model.username}: $e",
      );
      lastError = e is Exception ? e : Exception(e.toString());
      continue;
    }
  }

  kretaHost.logger.severe(
    "All token refresh attempts failed for user: ${model.username}",
  );
  throw lastError ?? Exception("Token refresh failed after all retries");
}
