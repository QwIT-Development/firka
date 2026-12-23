import 'dart:ui';

import 'package:firka/app/app_state.dart';
import 'package:firka/plugins/dart_host.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:path_provider/path_provider.dart';

/// Opens the plugin runtime of this isolate into [init]. A plugin that fails
/// is logged and left out; the app runs without it.
Future<void> openPlugins(
  AppInitialization init, {
  required bool headless,
}) async {
  final host = FirkaPluginHost(init.isar, headless: headless);
  final manager = await PluginManager.open(
    isar: init.isar,
    appDir: init.appDir,
    cacheDir: await getApplicationCacheDirectory(),
    devInfo: init.devInfo,
    appVersion: init.packageInfo.version,
    locale: PlatformDispatcher.instance.locale.languageCode,
    headless: headless,
    host: host,
  );
  host.manager = manager;
  init.plugins = manager;
}
