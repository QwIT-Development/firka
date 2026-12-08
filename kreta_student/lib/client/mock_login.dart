import 'package:dio/dio.dart';
import 'package:kreta_common/kreta_common.dart';
import 'package:kreta_student/client/kreta_host.dart';
import 'package:kreta_student/consts.dart';

Future<TokenGrantResponse> mockLogin(String username, String password) async {
  final headers = <String, String>{
    "content-type": "application/x-www-form-urlencoded; charset=UTF-8",
    "accept": "*/*",
    "user-agent": kretaHost.userAgent,
  };

  final formData = <String, String>{
    "grant_type": "password",
    "username": username,
    "password": password,
    "client_id": Constants.clientId,
  };

  final response = await kretaHost.dio.post(
    kretaHost.rewriteUrl(KretaEndpoints.tokenGrantUrl),
    options: Options(headers: headers),
    data: formData,
  );

  switch (response.statusCode) {
    case 200:
      return TokenGrantResponse.fromJson(response.data);
    case 401:
      throw Exception("Invalid credentials");
    default:
      throw Exception(
        "Failed to get access token, response code: ${response.statusCode}",
      );
  }
}
