import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/release_type.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:pub_semver/pub_semver.dart';

const _defaultBaseUrl =
    'https://git.firka.app/api/packages/firka/generic/firka-plugins/index/';
const _checkInterval = Duration(hours: 12);

/// The `firka:plugin` API this host implements. The runtime does not expose
/// it: a plugin built for a newer minor uses imports this host lacks
final _hostApi = Version(1, 0, 0);

/// An `api` is a major.minor, which pub_semver cannot parse on its own
Version _version(String v) =>
    Version.parse(v.split('.').length == 2 ? '$v.0' : v);

String _baseUrl(String? override) {
  if (override != null) return override;
  // a test server address must not ship in a release
  const env = kDebugMode
      ? String.fromEnvironment('FIRKA_PLUGIN_INDEX_URL')
      : '';
  return env.isEmpty ? _defaultBaseUrl : env;
}

/// Checks the signed update index and stages newer plugin versions. Nothing
/// here changes a running plugin: staged versions start on the next cold
/// start. Failures are logged and skipped, an update is never urgent
class PluginUpdater {
  PluginUpdater(
    this.manager, {
    Dio? client,
    SettingsRepository? settings,
    String? baseUrl,
    ReleaseType? release,
    DateTime Function()? now,
  }) : client = client ?? dio,
       settings = settings ?? Settings,
       baseUrl = _baseUrl(baseUrl),
       release = release ?? releaseType,
       now = now ?? DateTime.now;

  final PluginManager manager;
  final Dio client;
  final SettingsRepository settings;
  final String baseUrl;
  final ReleaseType release;
  final DateTime Function() now;

  /// Returns how many updates were staged. Skipped unless [force] when the
  /// last successful check is under 12 h old
  Future<int> check({bool force = false}) async {
    final last = int.tryParse(
      settings.get(SettingsRegistry.pluginUpdateCheckedAt),
    );
    final since = now().millisecondsSinceEpoch - (last ?? 0);
    if (!force && last != null && since < _checkInterval.inMilliseconds) {
      return 0;
    }
    final Map<String, Object?> index;
    try {
      index = await _loadIndex();
    } catch (e, st) {
      logger.warning('[Plugins] update check skipped: $e', e, st);
      return 0;
    }
    await settings.setSilently(
      SettingsRegistry.pluginIndexSequence,
      '${index['sequence']}',
    );
    await settings.setSilently(
      SettingsRegistry.pluginUpdateCheckedAt,
      '${now().millisecondsSinceEpoch}',
    );

    var staged = 0;
    for (final plugin in manager.plugins) {
      try {
        final entry = _newest(index, plugin);
        if (entry == null) continue;
        await _install(entry, plugin);
        staged++;
      } catch (e, st) {
        logger.warning('[Plugins] update of ${plugin.id} skipped: $e', e, st);
      }
    }
    return staged;
  }

  Future<Map<String, Object?>> _loadIndex() async {
    Future<List<int>> get(String name) async => (await client.get(
      '$baseUrl$name',
      options: Options(responseType: ResponseType.bytes),
    )).data;

    final (json, sig, pem) = await (
      get('index.json'),
      get('index.json.sig'),
      get('index.pem'),
    ).wait;
    return manager.runtime.verifyIndex(
      json,
      sig,
      utf8.decode(pem),
      int.tryParse(settings.get(SettingsRegistry.pluginIndexSequence)) ?? 0,
    );
  }

  /// The highest version on the app's release line or a more stable one that
  /// runs on this host and app and is newer than everything already installed
  /// or staged
  Map<String, Object?>? _newest(
    Map<String, Object?> index,
    LoadedPlugin plugin,
  ) {
    final entries = (index['plugins'] as List).cast<Map<String, Object?>>();
    final published =
        entries.firstWhere(
              (e) => e['id'] == plugin.id,
              orElse: () => {},
            )['versions']
            as List? ??
        const [];
    final app = Version.parse(manager.appVersion);
    final bad = plugin.state.badVersions;
    Map<String, Object?>? best;
    for (final version in published.cast<Map<String, Object?>>()) {
      final number = version['version'] as String;
      if (!_runsHere(version, app) || bad.contains(number)) continue;
      if (Version.parse(number) <=
          Version.parse(plugin.state.stagedVersion ?? plugin.state.version)) {
        continue;
      }
      if (best == null ||
          Version.parse(number) > Version.parse(best['version'] as String)) {
        best = version;
      }
    }
    return best;
  }

  bool _runsHere(Map<String, Object?> version, Version app) {
    if (!release.accepts(ReleaseType.parse(version['release'] as String))) {
      return false;
    }
    final api = _version(version['api'] as String);
    if (api.major != _hostApi.major || api.minor > _hostApi.minor) return false;
    return Version.parse(version['min-app'] as String) <= app;
  }

  Future<void> _install(Map<String, Object?> entry, LoadedPlugin plugin) async {
    // kept in memory only: the runtime extracts what it needs from the bytes
    final bytes = await client
        .get(
          entry['url'] as String,
          options: Options(responseType: ResponseType.bytes),
        )
        .then((r) => r.data!);
    if (bytes.length != entry['size']) {
      throw StateError(
        'size ${bytes.length} is not the published ${entry['size']}',
      );
    }
    if (sha512.convert(bytes).toString() != entry['sha512']) {
      throw StateError('sha512 does not match the published one');
    }
    final info = await manager.runtime.install(bytes);
    await manager.stageUpdate(info);
  }
}
