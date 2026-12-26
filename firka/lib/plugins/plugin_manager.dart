import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/dev/mock_backend.dart';
import 'package:firka/plugins/plugin_school_backend.dart';
import 'package:firka_api/firka_api.dart';
import 'package:firka_common/data/isar_writes.dart';
import 'package:firka_common/data/models/plugin_state_model.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:isar_community/isar.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';

/// Permissions that get a toggle at install; the rest are granted with the plugin
bool isSensitive(PluginInfo info, String permission) =>
    info.sensitive.contains(permission);

/// An installed plugin and what the user allowed it
class LoadedPlugin {
  LoadedPlugin(this.info, this.state, {this.error});

  PluginInfo info;
  final PluginStateModel state;

  /// Why it is not running, when [state] is enabled but loading failed
  Object? error;

  String get id => info.id;

  bool get running => state.enabled && error == null;

  bool allows(String permission) =>
      running && state.grants.contains(permission);

  /// Whether the plugin works with accounts on the [platform] leaf. A
  /// non-platform plugin without platforms works with every platform.
  bool supports(String platform) {
    if (info.platforms.isEmpty) return info.category != 'platform';
    return info.platforms.any(
      (pl) =>
          pl.id == platform ||
          platform.startsWith('${pl.id}/') ||
          pl.subs.any((s) => s.id == platform),
    );
  }
}

/// A plugin screen the nav layout can show
class PluginScreen {
  const PluginScreen(this.plugin, this.screen);

  final LoadedPlugin plugin;
  final ScreenInfo screen;

  /// How [NavLayout] stores it
  String get navKey => 'plugin:${plugin.id}/${screen.id}';

  String get path => '/plugin/${plugin.id}/${screen.id}';
}

/// Owns this isolate's plugin runtime and the plugins' saved state
class PluginManager extends ChangeNotifier {
  PluginManager._(this.isar, this.runtime, this.headless, this.appVersion);

  final Isar isar;
  final Plugins runtime;
  final bool headless;

  /// Semver without any build or pre-release suffix
  final String appVersion;

  final Map<String, LoadedPlugin> _plugins = {};
  final Map<String, PluginSchoolBackend> _backends = {};

  static const _bundledDir = 'assets/plugins/';

  static Future<PluginManager> open({
    required Isar isar,
    required Directory appDir,
    required Directory cacheDir,
    required DeviceInfo devInfo,
    required String appVersion,
    required String locale,
    required bool headless,
    required PluginHost host,
  }) async {
    final root = p.join(appDir.path, 'plugins');
    final runtime = await Plugins.open(
      RuntimeOptions(
        dataDir: p.join(root, 'data'),
        cacheDir: p.join(cacheDir.path, 'plugins'),
        installedDir: p.join(root, 'installed'),
        appVersion: appVersion,
        locale: locale,
        rewriteBase: MockBackend.base,
        headless: headless,
        deviceModel: devInfo.model,
        osVersion: devInfo.versionRelease,
        sdkVersion: devInfo.versionSdkInt,
        allowDevRoot: kDebugMode,
      ),
      host,
    );
    final manager = PluginManager._(isar, runtime, headless, appVersion);
    await manager._relocate(p.join(root, 'installed'));
    if (!headless) await manager._installBundled();
    await manager._loadAll();
    return manager;
  }

  /// Loads every plugin the way the next cold start would: staged versions
  /// promoted, then reloaded
  @visibleForTesting
  static Future<PluginManager> reopen(PluginManager previous) async {
    final manager = PluginManager._(
      previous.isar,
      previous.runtime,
      previous.headless,
      previous.appVersion,
    );
    await manager._loadAll();
    return manager;
  }

  /// Every installed plugin, running or not
  List<LoadedPlugin> get plugins => List.unmodifiable(_plugins.values);

  LoadedPlugin? byId(String id) => _plugins[id];

  /// The plugin that provides [backendId], whether it runs or not
  LoadedPlugin? providerOf(String backendId) =>
      _plugins.values.where((p) => p.info.backend?.id == backendId).firstOrNull;

  /// Backends of running platform plugins
  List<SchoolBackend> get backends => List.unmodifiable(_backends.values);

  Iterable<PluginScreen> get screens sync* {
    for (final plugin in _plugins.values) {
      if (!plugin.allows('ui.screen')) continue;
      for (final screen in plugin.info.screens) {
        yield PluginScreen(plugin, screen);
      }
    }
  }

  /// iOS moves the app's data to a new path on every install, which breaks the
  /// saved ones
  Future<void> _relocate(String installedDir) => _write(() async {
    final states = await isar.pluginStateModels.where().findAll();
    for (final state in states) {
      String dirOf(String version) =>
          p.join(installedDir, state.pluginId, version);
      final staged = state.stagedVersion;
      final previous = state.previousVersion;
      state
        ..dir = dirOf(state.version)
        ..stagedDir = staged == null ? null : dirOf(staged)
        ..previousDir = previous == null ? null : dirOf(previous);
    }
    await isar.pluginStateModels.putAll(states);
  });

  Future<void> _installBundled() async {
    final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
    for (final asset in assets.listAssets()) {
      if (!asset.startsWith(_bundledDir) || !asset.endsWith('.fpk')) continue;
      try {
        final bytes = (await rootBundle.load(asset)).buffer.asUint8List();
        final id = p.basenameWithoutExtension(asset);
        final saved = await _state(id);
        // installing on every start would cost a verify and an extract, and
        // the package only changes with the app
        final hash = sha256.convert(bytes).toString();
        if (saved?.bundledHash == hash) continue;
        final info = await runtime.install(bytes);
        // a downloaded update newer than what ships with the app stays; the
        // same version is a rebuild and replaces the copy
        if (saved != null &&
            Version.parse(saved.version) > Version.parse(info.version)) {
          await _write(() async {
            await isar.pluginStateModels.put(saved..bundledHash = hash);
          });
          continue;
        }
        await _commit(
          info,
          builtin: true,
          grants: {...info.required_, ...info.optional},
          bundledHash: hash,
        );
      } catch (e, st) {
        logger.severe('[Plugins] bundled $asset failed to install: $e', e, st);
      }
    }
  }

  /// Through the app's write queue: Isar refuses a sync transaction while an
  /// async one runs, and the school client writes synchronously
  Future<T> _write<T>(Future<T> Function() body) =>
      isarWrite(() => isar.writeTxn(body));

  Future<PluginStateModel?> _state(String id) =>
      isar.pluginStateModels.filter().pluginIdEqualTo(id).findFirst();

  Future<void> _loadAll() async {
    final states = await isar.pluginStateModels.where().findAll();
    for (final state in states) {
      // a bundled package installed a moment ago is running already
      if (_plugins.containsKey(state.pluginId)) continue;
      await _promoteStaged(state);
      await _load(state);
    }
    notifyListeners();
  }

  /// Staged updates become active only on a cold start, so a running plugin
  /// never changes version under the user
  Future<void> _promoteStaged(PluginStateModel state) async {
    final staged = state.stagedVersion;
    final dir = state.stagedDir;
    if (staged == null || dir == null || state.stagedNeedsApproval) return;
    final previous = (state.version, state.dir);
    await _write(() async {
      state
        ..previousVersion = previous.$1
        ..previousDir = previous.$2
        ..version = staged
        ..dir = dir
        ..stagedVersion = null
        ..stagedDir = null;
      await isar.pluginStateModels.put(state);
    });
  }

  Future<void> _load(PluginStateModel state) async {
    final existing = _plugins[state.pluginId];
    if (!state.enabled) {
      if (existing != null && existing.running) {
        await runtime.unload(state.pluginId);
      }
      _backends.remove(state.pluginId);
      _plugins[state.pluginId] = LoadedPlugin(
        existing?.info ?? await _peek(state),
        state,
      );
      return;
    }
    try {
      final info = await runtime.load(
        state.dir,
        state.grants,
        _settings(state),
      );
      final plugin = LoadedPlugin(info, state);
      _plugins[info.id] = plugin;
      final backend = info.backend;
      if (backend != null && state.grants.contains('backend.provide')) {
        _backends[info.id] = PluginSchoolBackend(runtime, info, backend);
      } else {
        _backends.remove(info.id);
      }
      final replaced = state.previousVersion;
      if (replaced != null) {
        await _write(() async {
          state
            ..previousVersion = null
            ..previousDir = null;
          await isar.pluginStateModels.put(state);
        });
        // the update runs, so the version it replaced is never loaded again
        await runtime.removeInstalled(state.pluginId, replaced);
      }
    } catch (e, st) {
      logger.severe('[Plugins] ${state.pluginId} failed to load: $e', e, st);
      if (await _rollBack(state)) return _load(state);
      _backends.remove(state.pluginId);
      _plugins[state.pluginId] = LoadedPlugin(
        existing?.info ?? await _peek(state),
        state,
        error: e,
      );
    }
  }

  /// A freshly promoted version that does not start is never tried again
  Future<bool> _rollBack(PluginStateModel state) async {
    final version = state.previousVersion;
    final dir = state.previousDir;
    if (version == null || dir == null) return false;
    await _write(() async {
      state
        ..badVersions = [...state.badVersions, state.version]
        ..version = version
        ..dir = dir
        ..previousVersion = null
        ..previousDir = null;
      await isar.pluginStateModels.put(state);
    });
    return true;
  }

  Future<PluginInfo> _peek(PluginStateModel state) =>
      runtime.inspect(state.dir);

  static Map<String, wit.Value> _settings(PluginStateModel state) {
    final json = jsonDecode(state.settingsJson) as Map<String, Object?>;
    return {for (final e in json.entries) e.key: wit.Value.fromJson(e.value)};
  }

  /// Checks a package and returns its manifest; nothing is active until
  /// [install] after the user agreed to its permissions
  Future<PluginInfo> preview(List<int> bytes) => runtime.install(bytes);

  /// [optional] are the optional permissions the user turned on
  Future<void> install(PluginInfo info, Set<String> optional) async {
    final existing = await _state(info.id);
    if (existing != null && existing.badVersions.contains(info.version)) {
      throw StateError('${info.id} ${info.version} failed to start before');
    }
    await _commit(
      info,
      builtin: false,
      grants: {...info.required_, ...optional},
    );
    notifyListeners();
  }

  Future<void> _commit(
    PluginInfo info, {
    required bool builtin,
    required Set<String> grants,
    String? bundledHash,
  }) async {
    final state =
        await _state(info.id) ??
        (PluginStateModel()
          ..pluginId = info.id
          ..version = info.version
          ..dir = info.dir);
    final wasRunning = _plugins[info.id]?.running ?? false;
    await _write(() async {
      state
        ..version = info.version
        ..dir = info.dir
        ..builtin = builtin
        ..bundledHash = bundledHash
        ..grants = builtin
            ? grants.toList()
            // a revoked optional permission stays revoked across updates
            : {...state.grants.where(grants.contains), ...grants}.toList()
        ..stagedVersion = null
        ..stagedDir = null
        ..stagedNeedsApproval = false;
      await isar.pluginStateModels.put(state);
    });
    if (wasRunning) await runtime.unload(info.id);
    await _load(state);
  }

  /// An update that becomes active on the next cold start, see [_promoteStaged].
  /// Does nothing unless [info] is newer than what is installed and staged; a
  /// version that failed to start is never staged again
  Future<void> stageUpdate(PluginInfo info) async {
    // the loaded plugin shows this very object, not a fresh copy from Isar
    final state = _plugins[info.id]?.state;
    if (state == null) return;
    final version = Version.parse(info.version);
    if (state.badVersions.contains(info.version) ||
        version <= Version.parse(state.version)) {
      return;
    }
    final staged = state.stagedVersion;
    if (staged != null && version <= Version.parse(staged)) return;
    await _write(() async {
      state
        ..stagedVersion = info.version
        ..stagedDir = info.dir
        ..stagedNeedsApproval = info.required_.any(
          (p) => !state.grants.contains(p),
        );
      await isar.pluginStateModels.put(state);
    });
    if (staged case final older?) {
      await runtime.removeInstalled(info.id, older);
    }
    notifyListeners();
  }

  Future<void> uninstall(String id) async {
    final state = await _state(id);
    if (state == null || state.builtin) return;
    await runtime.forget(id);
    for (final version in {state.version, ?state.stagedVersion}) {
      await runtime.removeInstalled(id, version);
    }
    await _write(() => isar.pluginStateModels.delete(state.id));
    _plugins.remove(id);
    _backends.remove(id);
    notifyListeners();
  }

  Future<void> setEnabled(String id, bool enabled) async {
    final plugin = _plugins[id];
    if (plugin == null || plugin.state.enabled == enabled) return;
    await _write(() async {
      await isar.pluginStateModels.put(plugin.state..enabled = enabled);
    });
    await _load(plugin.state);
    notifyListeners();
  }

  /// Required permissions cannot be revoked; turning the plugin off is the
  /// way to take them back
  Future<void> setGranted(String id, String permission, bool granted) async {
    final plugin = _plugins[id];
    if (plugin == null) return;
    if (!granted && plugin.info.required_.contains(permission)) {
      throw ArgumentError.value(permission, 'permission', 'is required');
    }
    final grants = {...plugin.state.grants};
    if (!(granted ? grants.add(permission) : grants.remove(permission))) return;
    await _write(() async {
      await isar.pluginStateModels.put(plugin.state..grants = grants.toList());
    });
    if (plugin.running) await runtime.setGrants(id, grants);
    notifyListeners();
  }

  Future<Map<String, wit.Value>> settings(String id) => runtime.settings(id);

  /// From the settings page; the runtime tells the plugin through its hook
  Future<void> setSetting(String id, String key, wit.Value value) async {
    await runtime.setSetting(id, key, value);
    await persistSetting(id, key, value);
    notifyListeners();
  }

  /// Saves a value the runtime already holds
  Future<void> persistSetting(String id, String key, wit.Value value) async {
    final state = await _state(id);
    if (state == null) return;
    final json = jsonDecode(state.settingsJson) as Map<String, Object?>;
    json[key] = value.toJson();
    await _write(() async {
      await isar.pluginStateModels.put(state..settingsJson = jsonEncode(json));
    });
  }

  /// Hooks reach only plugins that hold their permission; the runtime checks
  Future<List<HookOutcome>> dispatch(HookCall hook) async {
    final outcomes = await runtime.dispatch(hook);
    for (final o in outcomes) {
      if (o.error != null) {
        logger.warning('[Plugins] ${o.plugin} ${hook.runtimeType}: ${o.error}');
      }
    }
    return outcomes;
  }

  /// Cards of every running plugin that supports the account's [platform]
  Future<List<(LoadedPlugin, wit.HomeCard)>> homeCards(
    int accountKey,
    String platform,
  ) async {
    final cards = <(LoadedPlugin, wit.HomeCard)>[];
    for (final plugin in _plugins.values) {
      if (!plugin.allows('ui.home-card') || !plugin.supports(platform)) {
        continue;
      }
      try {
        for (final card in await runtime.homeCards(plugin.id, accountKey)) {
          cards.add((plugin, card));
        }
      } catch (e, st) {
        logger.warning('[Plugins] ${plugin.id} home cards failed: $e', e, st);
      }
    }
    return cards;
  }

  void setLocale(String locale) {
    runtime.setLocale(locale);
    notifyListeners();
  }

  void setRewriteBase(String? base) => runtime.setRewriteBase(base);
}
