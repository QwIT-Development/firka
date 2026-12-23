// Runs the echo test plugin through the native library built for this machine, the same
// path the app takes on a phone.
import 'dart:io';

import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';

const _echo = 'app.firka.echo';

final _repo = Directory.current.parent.path;
final _target = '$_repo/target';

Future<void> _run(
  String exe,
  List<String> args, {
  String? cwd,
  Map<String, String>? env,
}) async {
  final r = await Process.run(
    exe,
    args,
    workingDirectory: cwd ?? _repo,
    environment: env,
  );
  if (r.exitCode != 0) {
    fail('$exe ${args.join(' ')}\n${r.stdout}\n${r.stderr}');
  }
}

/// Builds the echo plugin and signs it with the dev keys
Future<List<int>> _echoPackage(Directory tmp) async {
  final src = '$_repo/firka_plugin_core/crates/runtime/testdata/echo_plugin';
  await _run(
    'cargo',
    ['build', '--release', '--target', 'wasm32-wasip2'],
    cwd: src,
    env: {'CARGO_TARGET_DIR': '$_target/guest'},
  );
  final stage = Directory('${tmp.path}/stage')..createSync();
  File('$src/firka-plugin.toml').copySync('${stage.path}/firka-plugin.toml');
  Directory('${stage.path}/l10n').createSync();
  File('$src/l10n/en.json').copySync('${stage.path}/l10n/en.json');
  File('$_target/guest/wasm32-wasip2/release/echo_plugin.wasm')
      .copySync('${stage.path}/plugin.wasm');
  final dev = '$_repo/firka_plugin_core/crates/runtime/testdata/dev';
  final tool = ['run', '-q', '-p', 'firka-plugin-tool', '--'];
  await _run('cargo', [
    ...tool,
    'pack',
    stage.path,
    '-o',
    '${tmp.path}/echo.unsigned.fpk',
  ]);
  await _run('cargo', [
    ...tool,
    'sign',
    '${tmp.path}/echo.unsigned.fpk',
    '--key',
    '$dev/signer.key.pem',
    '--chain',
    '$dev/chain.pem',
    '-o',
    '${tmp.path}/echo.fpk',
  ]);
  return File('${tmp.path}/echo.fpk').readAsBytesSync();
}

class _Host implements PluginHost {
  final persisted = <String, Value>{};

  @override
  void log(String plugin, String level, String message) {}

  @override
  Future<void> persistSetting(String plugin, String key, Value value) async {
    persisted[key] = value;
  }

  @override
  Future<bool> requestPermission(String plugin, String permission) async =>
      false;

  @override
  Future<void> postNotification(
    String plugin,
    Notification notification,
  ) async {}

  @override
  Future<void> cancelNotification(String plugin, String id) async {}

  @override
  Future<List<Account>> accounts() async => const [];

  @override
  Future<Records?> schoolData(String plugin, SchoolDataCall call) async => null;

  @override
  Future<String?> ui(String plugin, UiCall call) async => null;
}

String _countText(UiTree tree) {
  final node = tree.nodes.firstWhere((n) => n.key == 'count');
  return (node.kind as NodeKindText).text.value;
}

void main() {
  late Directory tmp;
  late Plugins plugins;
  late PluginInfo info;
  final host = _Host();

  setUpAll(() async {
    tmp = Directory.systemTemp.createTempSync('firka_plugins_test');
    await _run('cargo', [
      'build',
      '-p',
      'firka_plugin_core',
      '--features',
      'dev-root',
    ]);
    final package = await _echoPackage(tmp);
    await Plugins.loadLibrary(
      ExternalLibrary.open('$_target/debug/libfirka_plugin_core.so'),
    );
    plugins = await Plugins.open(
      RuntimeOptions(
        dataDir: '${tmp.path}/data',
        cacheDir: '${tmp.path}/cache',
        installedDir: '${tmp.path}/installed',
        appVersion: '1.4.0',
        locale: 'en',
        headless: false,
        deviceModel: 'test',
        osVersion: '1',
        sdkVersion: '1',
        allowDevRoot: true,
      ),
      host,
    );
    final installed = await plugins.install(package);
    info = await plugins.load(installed.dir, [
      'ui.screen',
      'hook.app-start',
      'hook.app-lifecycle',
    ], {});
  });

  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('the manifest reaches Dart', () {
    expect(info.id, _echo);
    expect(info.category, 'feature');
    expect(info.sensitive, contains('net.http'));
    expect(info.screens.map((s) => s.id), ['main', 'loop']);
  });

  test('render and events go through the plugin, and settings it saves reach the host', () async {
    expect(_countText(await plugins.render(_echo, 'screen:main')), 'count=0');
    final tree = await plugins.handleEvent(
      _echo,
      const UiEvent(
        surface: 'screen:main',
        handler: 'inc',
        data: EventDataTap(),
      ),
    );
    expect(_countText(tree!), 'count=1');
    expect(host.persisted['count'], const ValueInt(1));
  });

  test('a call the plugin is not granted raises a typed error', () async {
    expect(
      () => plugins.homeCards(_echo, 1),
      throwsA(
        isA<PluginCallError>().having(
          (e) => e.kind,
          'kind',
          PluginErrorKind.permissionDenied,
        ),
      ),
    );
  });

  test('hooks report per plugin and storage works through them', () async {
    final results = await plugins.dispatch(
      const AppLifecycleHook(AppState.resumed),
    );
    expect(results.map((r) => (r.plugin, r.error)), [(_echo, null)]);
    final settings = await plugins.settings(_echo);
    expect(settings['storage_ok'], const ValueStr('1:hello'));
  });
}
