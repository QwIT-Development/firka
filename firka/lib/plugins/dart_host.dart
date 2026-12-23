import 'package:firka/app/app_state.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka/plugins/school_data_host.dart';
import 'package:firka/plugins/settings/permission_request_sheet.dart';
import 'package:firka/plugins/ui/plugin_ui_bus.dart';
import 'package:firka/services/local_notification_service.dart';
import 'package:firka_common/data/cache_manager.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:isar_community/isar.dart';
import 'package:logging/logging.dart';

/// An account as plugins see it
wit.Account accountOf(TokenModel t, {required bool active}) => wit.Account(
  accountKey: t.key,
  backendId: t.backendId,
  platform: t.toSession().platform,
  displayName: CacheManager(t).findStudentOrNull()?.name ?? t.username,
  institution: t.iss,
  active: active,
);

/// What plugins reach of the app. The runtime has already checked the
/// plugin's permissions before any of these run.
class FirkaPluginHost implements PluginHost {
  FirkaPluginHost(this.isar, {required this.headless});

  final Isar isar;
  final bool headless;

  /// Set once the manager is open; plugins cannot call in before that
  late PluginManager manager;

  static final _log = Logger('Plugins');

  @override
  void log(String plugin, String level, String message) {
    final lvl = switch (level) {
      'debug' => Level.FINE,
      'warn' => Level.WARNING,
      'error' => Level.SEVERE,
      _ => Level.INFO,
    };
    _log.log(lvl, '[$plugin] $message');
  }

  @override
  Future<void> persistSetting(String plugin, String key, wit.Value value) =>
      manager.persistSetting(plugin, key, value);

  @override
  Future<bool> requestPermission(String plugin, String permission) async {
    final loaded = manager.byId(plugin);
    final context = navigatorKey.currentContext;
    // a background run cannot ask, and asking again for something granted
    // would only annoy
    if (loaded == null || headless || context == null || !context.mounted) {
      return loaded?.state.grants.contains(permission) ?? false;
    }
    if (loaded.state.grants.contains(permission)) return true;
    return showPermissionRequestSheet(context, loaded, permission);
  }

  @override
  Future<void> postNotification(String plugin, wit.Notification n) async {
    final name = manager.byId(plugin)?.info.name ?? plugin;
    await LocalNotificationService.showForPlugin(
      plugin: plugin,
      pluginName: name,
      channel: n.channel,
      id: n.id,
      title: n.title,
      body: n.body,
      deepLink: n.deepLink,
    );
  }

  @override
  Future<void> cancelNotification(String plugin, String id) =>
      LocalNotificationService.cancelForPlugin(plugin, id);

  @override
  Future<List<wit.Account>> accounts() async {
    final active = initData.settings.getSelectedToken()?.key;
    final tokens = await isar.tokenModels.where().findAll();
    return [for (final t in tokens) accountOf(t, active: t.key == active)];
  }

  @override
  Future<Records?> schoolData(String plugin, SchoolDataCall call) =>
      handleSchoolData(plugin, call);

  @override
  Future<String?> ui(String plugin, UiCall call) {
    if (headless) {
      throw const PluginHostException(
        wit.HostErrorInvalid('no ui in a background run'),
      );
    }
    return PluginUiBus.instance.handle(plugin, call);
  }
}
