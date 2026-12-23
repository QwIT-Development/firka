import 'dart:convert';

import 'package:firka_plugin_core/src/calls.dart';
import 'package:firka_plugin_core/src/rust/api/plugins.dart';
import 'package:firka_plugin_core/src/rust/frb_generated.dart';
import 'package:firka_plugin_core/src/wit/wit.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';

/// What the app does for plugins. Throw [PluginHostException] to hand a plugin a
/// specific host-error; anything else reaches it as an io error.
abstract interface class PluginHost {
  void log(String plugin, String level, String message);

  Future<void> persistSetting(String plugin, String key, Value value);

  /// Shows the consent sheet; true if granted, which the app also stores
  Future<bool> requestPermission(String plugin, String permission);

  Future<void> postNotification(String plugin, Notification notification);

  Future<void> cancelNotification(String plugin, String id);

  Future<List<Account>> accounts();

  /// Reads return the records; writes return null
  Future<Records?> schoolData(String plugin, SchoolDataCall call);

  /// A popup returns the chosen action id; the rest return null
  Future<String?> ui(String plugin, UiCall call);
}

class PluginHostException implements Exception {
  const PluginHostException(this.error);

  final HostError error;

  @override
  String toString() => 'PluginHostException(${jsonEncode(error.toJson())})';
}

/// A platform plugin's backend refused the call
class BackendException implements Exception {
  const BackendException(this.error);

  final BackendError error;

  @override
  String toString() => 'BackendException(${jsonEncode(error.toJson())})';
}

class HookOutcome {
  const HookOutcome(this.plugin, this.error);

  final String plugin;
  final String? error;
}

/// The plugin runtime of this isolate
class Plugins {
  Plugins._(this._rt);

  final PluginRuntime _rt;

  /// Loads the native library once per isolate. Apps get it from the
  /// bundle; tests on a desktop pass the host build.
  static Future<void> loadLibrary([ExternalLibrary? library]) async {
    if (!RustLib.instance.initialized) {
      await RustLib.init(externalLibrary: library);
    }
  }

  static Future<Plugins> open(RuntimeOptions options, PluginHost host) async {
    await loadLibrary();
    final rt = await PluginRuntime.open(
      options: options,
      hostCall: (plugin, method, args) => _dispatch(host, plugin, method, args),
      log: (plugin, level, message) => host.log(plugin, level, message),
    );
    return Plugins._(rt);
  }

  static Future<String> _dispatch(
    PluginHost host,
    String plugin,
    String method,
    String args,
  ) async {
    try {
      final a = jsonDecode(args);
      final Object? result = switch (method) {
        'persist_setting' =>
          await host
              .persistSetting(
                plugin,
                (a as List)[0] as String,
                Value.fromJson(a[1]),
              )
              .then((_) => null),
        'request_permission' => await host.requestPermission(
          plugin,
          a as String,
        ),
        'post_notification' =>
          await host
              .postNotification(plugin, Notification.fromJson(a))
              .then((_) => null),
        'cancel_notification' =>
          await host.cancelNotification(plugin, a as String).then((_) => null),
        'accounts' => [for (final acc in await host.accounts()) acc.toJson()],
        'school_data' => (await host.schoolData(
          plugin,
          SchoolDataCall.fromJson(a),
        ))?.toJson(),
        'ui' => await host.ui(plugin, UiCall.fromJson(a)),
        _ => throw PluginHostException(
          HostErrorInvalid('unknown host call $method'),
        ),
      };
      return jsonEncode({'Ok': result});
    } on PluginHostException catch (e) {
      return jsonEncode({'Err': e.error.toJson()});
    } catch (e) {
      return jsonEncode({
        'Err': {'Io': e.toString()},
      });
    }
  }

  /// Verifies and extracts a package; call [load] once the user agreed to its permissions
  Future<PluginInfo> install(List<int> bytes) => _rt.install(bytes: bytes);

  /// The manifest of an extracted plugin, without running it
  Future<PluginInfo> inspect(String dir) => _rt.inspect(dir: dir);

  Future<void> removeInstalled(String id, String version) =>
      _rt.removeInstalled(id: id, version: version);

  Future<PluginInfo> load(
    String dir,
    Iterable<String> grants,
    Map<String, Value> settings,
  ) => _rt.load(
    dir: dir,
    grants: grants.toList(),
    settingsJson: jsonEncode({
      for (final e in settings.entries) e.key: e.value.toJson(),
    }),
  );

  Future<void> unload(String id) => _rt.unload(id: id);

  /// Unloads the plugin and drops its collections
  Future<void> forget(String id) => _rt.forget(id: id);

  Future<void> setGrants(String id, Iterable<String> grants) =>
      _rt.setGrants(id: id, grants: grants.toList());

  Future<Map<String, Value>> settings(String id) async {
    final json =
        jsonDecode(await _rt.settingsJson(id: id)) as Map<String, Object?>;
    return {for (final e in json.entries) e.key: Value.fromJson(e.value)};
  }

  Future<void> setSetting(String id, String key, Value value) =>
      _rt.setSetting(id: id, key: key, valueJson: jsonEncode(value.toJson()));

  Future<UiTree> render(String id, String surface) async =>
      UiTree.fromJson(jsonDecode(await _rt.render(id: id, surface: surface)));

  Future<UiTree?> handleEvent(String id, UiEvent event) async {
    final json = await _rt.handleEvent(
      id: id,
      eventJson: jsonEncode(event.toJson()),
    );
    return json == null ? null : UiTree.fromJson(jsonDecode(json));
  }

  Future<List<HomeCard>> homeCards(String id, int account) async {
    final json =
        jsonDecode(await _rt.homeCards(id: id, account: account)) as List;
    return [for (final c in json) HomeCard.fromJson(c)];
  }

  Future<List<HookOutcome>> dispatch(HookCall hook) async {
    final results = await _rt.dispatch(hookJson: jsonEncode(hook.toJson()));
    return [for (final r in results) HookOutcome(r.plugin, r.error)];
  }

  /// Throws [BackendException] when the backend itself refuses
  Future<BackendReply> backend(String id, BackendCall call) async {
    try {
      final json = await _rt.backend(
        id: id,
        callJson: jsonEncode(call.toJson()),
      );
      return BackendReply.fromJson(jsonDecode(json));
    } on PluginCallError catch (e) {
      if (e.kind == PluginErrorKind.backend) {
        throw BackendException(BackendError.fromJson(jsonDecode(e.message)));
      }
      rethrow;
    }
  }

  /// The decoded update index, if signed and at least [minSequence]
  Future<Map<String, Object?>> verifyIndex(
    List<int> json,
    List<int> signature,
    String chainPem,
    int minSequence,
  ) async {
    final verified = await _rt.verifyIndex(
      json: json,
      signature: signature,
      chainPem: chainPem,
      minSequence: BigInt.from(minSequence),
    );
    return jsonDecode(verified) as Map<String, Object?>;
  }

  /// Resolves an `@key` manifest label with the plugin's translations
  String label(String id, String label) => _rt.label(id: id, label: label);

  void setLocale(String locale) => _rt.setLocale(locale: locale);

  void setRewriteBase(String? base) => _rt.setRewriteBase(base: base);
}
