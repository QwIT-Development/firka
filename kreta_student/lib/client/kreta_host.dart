import 'package:dio/dio.dart';
import 'package:kreta_student/data/cache_manager.dart';
import 'package:logging/logging.dart';

/// What the KRÉTA client needs from the app running it. Set [kretaHost] in
/// every isolate before the first KretaClient or token call.
abstract class KretaHost {
  Dio get dio;
  Logger get logger;
  String get userAgent;

  /// Points a KRÉTA URL at the mock server when the app has one enabled.
  String rewriteUrl(String url);

  bool get needsReauth;
  void onFetching();
  void onFetchDone();
  void onFetchError(Object error);
  void onReauthNeeded();

  /// Called after fresh data was written to the cache.
  void onCacheChanged();

  /// Lets the app add grades it keeps itself (the grade backup) to [fresh].
  Future<List<Object?>> extendGrades(CacheManager cache, List<Object?> fresh);
}

late KretaHost kretaHost;
