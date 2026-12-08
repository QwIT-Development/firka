import 'package:dio/dio.dart';
import 'package:firka/app/app_state.dart' as app;
import 'package:firka/core/dev/mock_backend.dart';
import 'package:firka/services/grade_backup_service.dart';
import 'package:firka_common/core/bloc/toast_cubit.dart';
import 'package:kreta_student/client/kreta_host.dart';
import 'package:kreta_student/data/cache_manager.dart';
import 'package:logging/logging.dart';

class FirkaKretaHost implements KretaHost {
  @override
  Dio get dio => app.dio;

  @override
  Logger get logger => app.logger;

  @override
  String get userAgent => app.initData.userAgent;

  @override
  String rewriteUrl(String url) => MockBackend.rewrite(url);

  @override
  bool get needsReauth =>
      app.initData.toastCubit.state.type == ActiveToastType.reauth;

  @override
  void onFetching() => app.initData.toastCubit.setActiveToast(.fetching);

  @override
  void onFetchDone() => app.initData.toastCubit.setActiveToast(.none);

  @override
  void onFetchError(Object error) =>
      app.initData.toastCubit.setActiveToast(.error, error);

  @override
  void onReauthNeeded() => app.initData.toastCubit.setActiveToast(.reauth);

  @override
  void onCacheChanged() => app.initData.homeRefreshCubit.requestRefresh();

  @override
  Future<List<Object?>> extendGrades(CacheManager cache, List<Object?> fresh) =>
      GradeBackupService.withSaved(cache, fresh);
}
