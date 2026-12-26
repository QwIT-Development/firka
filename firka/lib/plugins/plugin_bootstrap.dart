import 'dart:ui';

import 'package:firka/app/app_state.dart';
import 'package:firka/plugins/dart_host.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:flutter_brotli/flutter_brotli.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pub_semver/pub_semver.dart';

/// Opens the plugin runtime of this isolate into [init]. A plugin that fails
/// is logged and left out; the app runs without it.
Future<void> openPlugins(
  AppInitialization init, {
  required bool headless,
}) async {
  // Release builds ship the library compressed and without a soname, so the
  // unpacked copy has to be opened by its full path.
  final library = await FlutterBrotli.nativeLibraryPath(
    'libfirka_plugin_core.so',
  );
  await Plugins.loadLibrary(
    library == null ? null : ExternalLibrary.open(library),
  );
  final host = FirkaPluginHost(init.isar, headless: headless);
  final manager = await PluginManager.open(
    isar: init.isar,
    appDir: init.appDir,
    cacheDir: await getApplicationCacheDirectory(),
    devInfo: init.devInfo,
    appVersion: _release(init.packageInfo.version),
    locale: PlatformDispatcher.instance.locale.languageCode,
    headless: headless,
    host: host,
  );
  host.manager = manager;
  init.plugins = manager;
}

/// Debug builds are named like `1.3.2-debug`, which semver would sort before
/// the 1.3.2 that a plugin's min-app names, though it is the same code
String _release(String version) {
  final v = Version.parse(version);
  return Version(v.major, v.minor, v.patch).toString();
}
