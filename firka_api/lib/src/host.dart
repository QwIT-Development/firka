import 'package:dio/dio.dart';

/// What the app gives a backend to work with.
class BackendHost {
  final Dio dio;

  /// Points a backend url at a debug server instead, or returns it unchanged
  final String Function(String url) rewriteUrl;

  final String deviceModel;
  final String osVersion;
  final String sdkVersion;

  BackendHost({
    required this.dio,
    required this.rewriteUrl,
    required this.deviceModel,
    required this.osVersion,
    required this.sdkVersion,
  });
}
