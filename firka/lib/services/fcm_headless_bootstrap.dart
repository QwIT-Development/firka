import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/app/backend_neutral_migration.dart';
import 'package:firka/app/initialization.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/plugins/plugin_bootstrap.dart';
import 'package:firka/l10n/app_localizations_hu.dart';
import 'package:firka_common/data/database.dart';

/// Minimal, isolate-local stand-in for `initializeApp()` (see
/// `lib/app/initialization.dart`), used only by the FCM background message
/// isolate. That isolate has none of the running app's in-memory state (it's
/// a fresh Dart isolate, possibly a fresh process) — but `SchoolClient` reads
/// the global `initData` (for `backends`/`toastCubit`) unconditionally, so
/// something has to populate it before a background wakeup can fetch data.
///
/// Deliberately skips everything UI/theming/watch-sync related: those
/// either don't apply headlessly or actively assume a running app (native
/// platform channels registered on the main FlutterEngine, etc). A warm
/// background isolate handling multiple wakeups only bootstraps once, later
/// wakeups reload the settings because the app may have changed them since.
Future<void> bootstrapHeadless() async {
  if (initDone) {
    if (_headless) {
      await Settings.loadAll();
      await initLang(initData);
    }
    return;
  }

  final isar = await initDB();
  final settings = SettingsRepository(isar);
  await settings.loadAll();

  initData = AppInitialization(
    isar: isar,
    appDir: await getApplicationDocumentsDirectory(),
    // Real device info requires a MethodChannel handler that's only
    // registered on the main FlutterEngine; a placeholder is fine here,
    // it only affects the User-Agent header string.
    devInfo: DeviceInfo('background', '0', '0'),
    packageInfo: await PackageInfo.fromPlatform(),
    settings: settings,
    l10n: AppLocalizationsHu(),
    navigatorKey: GlobalKey<NavigatorState>(),
  );
  Settings = settings;
  await migrateBackendNeutralCacheOnce(isar);
  await openPlugins(initData, headless: true);
  await initLang(initData);
  _headless = true;
  initDone = true;
}

/// The main isolate also calls [bootstrapHeadless] for foreground pushes,
/// its settings are live and reloading them would race its own writes.
bool _headless = false;
