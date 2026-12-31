// Runs the updater against a local copy of the package registry, through the
// native library built for this machine.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/release_type.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka/plugins/plugin_updater.dart';
import 'package:firka_common/data/database.dart';
import 'package:flutter/services.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

const _echo = 'app.firka.echo';

final _repo = Directory.current.parent.path;
final _target = '$_repo/target';
final _dev = '$_repo/firka_plugin_core/crates/runtime/testdata/dev';
late List<int> _wasm;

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
  if (r.exitCode != 0) fail('$exe ${args.join(' ')}\n${r.stdout}\n${r.stderr}');
}

/// The echo plugin as a dev-signed package, with [edits] (whole manifest
/// lines) replacing the lines that start with the same key
Future<List<int>> _echoPackage(
  Directory tmp,
  String name,
  List<String> edits,
) async {
  final src = '$_repo/firka_plugin_core/crates/runtime/testdata/echo_plugin';
  final stage = Directory(p.join(tmp.path, name))..createSync();
  Directory(p.join(stage.path, 'l10n')).createSync();
  File(
    p.join(stage.path, 'l10n/en.json'),
  ).writeAsStringSync(File(p.join(src, 'l10n/en.json')).readAsStringSync());
  File(p.join(stage.path, 'plugin.wasm')).writeAsBytesSync(_wasm);
  final manifest = File(p.join(src, 'firka-plugin.toml')).readAsLinesSync();
  File(
    p.join(stage.path, 'firka-plugin.toml'),
  ).writeAsStringSync(_edited(manifest, edits).join('\n'));

  final tool = ['run', '-q', '-p', 'firka-plugin-tool', '--'];
  final fpk = p.join(tmp.path, '$name.fpk');
  final unsigned = p.join(tmp.path, '$name.unsigned.fpk');
  await _run('cargo', [...tool, 'pack', stage.path, '-o', unsigned]);
  await _run('cargo', [
    ...tool,
    'sign',
    unsigned,
    '--key',
    '$_dev/signer.key.pem',
    '--chain',
    '$_dev/chain.pem',
    '-o',
    fpk,
  ]);
  return File(fpk).readAsBytesSync();
}

List<String> _edited(List<String> lines, List<String> edits) => [
  for (final line in lines)
    edits.firstWhere(
      (e) => line.startsWith(e.substring(0, e.indexOf(' = ') + 4)),
      orElse: () => line,
    ),
];

class _Host implements PluginHost {
  @override
  void log(String plugin, String level, String message) {}

  @override
  Future<void> persistSetting(String plugin, String key, Value value) async {}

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

/// Serves [files] by path; a request for anything else is a 404
class _Registry {
  final files = <String, List<int>>{};
  late HttpServer _server;

  String get base => 'http://${_server.address.host}:${_server.port}/';

  Future<void> start() async {
    _server = (await HttpServer.bind(InternetAddress.loopbackIPv4, 0))
      ..listen((req) async {
        final bytes = files[req.uri.path.substring(1)];
        if (bytes == null) {
          req.response.statusCode = 404;
        } else {
          req.response.add(bytes);
        }
        await req.response.close();
      });
  }

  Future<void> stop() => _server.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // the test binding answers every HTTP request with 400; the updater talks
  // to a real local server
  HttpOverrides.global = null;
  final registry = _Registry();
  late Directory tmp;
  late Isar isar;
  late PluginManager manager;
  late SettingsRepository settings;

  /// Publishes [versions] as a dev-signed index with this [sequence]
  Future<void> publish(
    int sequence,
    List<Map<String, Object?>> versions,
  ) async {
    final file = File(p.join(tmp.path, 'index.json'));
    file.writeAsStringSync(
      jsonEncode({
        'format': 1,
        'sequence': sequence,
        'generated': '2027-01-02T10:00:00Z',
        'plugins': [
          {
            'id': _echo,
            'category': 'feature',
            'versions': [
              for (final v in versions)
                {
                  'version': v['version'],
                  'api': '1.0',
                  'min-app': '1.0.0',
                  'release': ?v['release'],
                  'size': v['size'],
                  'sha512': v['sha512'],
                  'url': '${registry.base}${v['file']}',
                },
            ],
          },
        ],
      }),
    );
    await _run('cargo', [
      'run',
      '-q',
      '-p',
      'firka-plugin-tool',
      '--',
      'index',
      'sign',
      '--index',
      file.path,
      '--key',
      '$_dev/signer.key.pem',
      '--chain',
      '$_dev/chain.pem',
    ]);
    for (final name in ['index.json', 'index.json.sig', 'index.pem']) {
      registry.files[name] = File(p.join(tmp.path, name)).readAsBytesSync();
    }
  }

  Map<String, Object?> entry(String version, {String? sha, String? release}) {
    final file = 'v$version.fpk';
    final bytes = registry.files[file]!;
    return {
      'version': '0.$version.0',
      'file': file,
      'size': bytes.length,
      'sha512': sha ?? sha512.convert(bytes).toString(),
      'release': ?release,
    };
  }

  PluginUpdater updater({DateTime Function()? now, ReleaseType? release}) =>
      PluginUpdater(
        manager,
        client: Dio(),
        settings: settings,
        baseUrl: registry.base,
        release: release,
        now: now,
      );

  String dir(String version) =>
      p.join(tmp.path, 'plugins', 'installed', _echo, version);

  /// every test runs a check, whatever the last one wrote about its age
  Future<int> check() => updater().check(force: true);

  setUpAll(() async {
    logger = Logger('updater_test');

    tmp = Directory.systemTemp.createTempSync('firka_updater_test');
    await _run('cargo', [
      'build',
      '-p',
      'firka_plugin_core',
      '--features',
      'dev-root',
    ]);
    await _run(
      'cargo',
      ['build', '--release', '--target', 'wasm32-wasip2'],
      cwd: '$_repo/firka_plugin_core/crates/runtime/testdata/echo_plugin',
      env: {'CARGO_TARGET_DIR': '$_target/guest'},
    );
    _wasm = File(
      '$_target/guest/wasm32-wasip2/release/echo_plugin.wasm',
    ).readAsBytesSync();
    await Plugins.loadLibrary(
      ExternalLibrary.open('$_target/debug/libfirka_plugin_core.so'),
    );
    await registry.start();
    // the app's database, in the test documents folder; a fresh temp dir, so
    // it is empty
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => tmp.path,
        );
    isar = await initDB();
    settings = SettingsRepository(isar);
    Settings = settings;
    manager = await PluginManager.open(
      isar: isar,
      appDir: tmp,
      cacheDir: tmp,
      devInfo: DeviceInfo('test', '1', '1'),
      appVersion: '1.4.0',
      locale: 'en',
      headless: true,
      host: _Host(),
    );
  });

  tearDownAll(() async {
    await registry.stop();
    tmp.deleteSync(recursive: true);
  });

  test('a newer version is staged and active after the next start', () async {
    registry.files['v1.fpk'] = await _echoPackage(tmp, 'v1', []);
    final installed = await manager.preview(registry.files['v1.fpk']!);
    await manager.install(installed, installed.optional.toSet());
    registry.files['v2.fpk'] = await _echoPackage(tmp, 'v2', [
      'version = "0.2.0"',
    ]);

    await publish(10, [entry('2')]);
    expect(await check(), 1);
    final state = manager.byId(_echo)!.state;
    expect(manager.byId(_echo)!.info.version, '0.1.0');
    expect((state.stagedVersion, state.stagedNeedsApproval), ('0.2.0', false));
    expect(settings.get(SettingsRegistry.pluginIndexSequence), '10');

    manager = await PluginManager.reopen(manager);
    final plugin = manager.byId(_echo)!;
    expect(
      (plugin.info.version, plugin.running, plugin.state.stagedVersion),
      ('0.2.0', true, null),
    );
  });

  test('a newer staged version replaces the older one on disk', () async {
    // 0.1.0 ran before the promoted 0.2.0 and was removed once 0.2.0 started
    expect(Directory(dir('0.2.0')).existsSync(), isTrue);
    expect(Directory(dir('0.1.0')).existsSync(), isFalse);

    registry.files['v3.fpk'] = await _echoPackage(tmp, 'v3', [
      'version = "0.3.0"',
    ]);
    await publish(11, [entry('3')]);
    expect(await check(), 1);
    expect(manager.byId(_echo)!.state.stagedVersion, '0.3.0');
    expect(Directory(dir('0.3.0')).existsSync(), isTrue);

    // 0.4.0 supersedes the staged 0.3.0
    registry.files['v4.fpk'] = await _echoPackage(tmp, 'v4', [
      'version = "0.4.0"',
    ]);
    await publish(12, [entry('4')]);
    expect(await check(), 1);
    expect(manager.byId(_echo)!.state.stagedVersion, '0.4.0');
    expect(Directory(dir('0.4.0')).existsSync(), isTrue);
    expect(Directory(dir('0.3.0')).existsSync(), isFalse);
    expect(Directory(dir('0.2.0')).existsSync(), isTrue);

    manager = await PluginManager.reopen(manager);
    expect(manager.byId(_echo)!.info.version, '0.4.0');
    expect(Directory(dir('0.2.0')).existsSync(), isFalse);
  });

  test('a version whose hash differs is skipped', () async {
    registry.files['v5.fpk'] = await _echoPackage(tmp, 'v5', [
      'version = "0.5.0"',
    ]);
    await publish(13, [entry('5', sha: '0' * 128)]);
    expect(await check(), 0);
    expect(manager.byId(_echo)!.state.stagedVersion, isNull);
    expect(Directory(dir('0.5.0')).existsSync(), isFalse);
    expect(settings.get(SettingsRegistry.pluginIndexSequence), '13');
  });

  test('an index older than the one seen is rejected', () async {
    await publish(9, [entry('5')]);
    expect(await check(), 0);
    expect(manager.byId(_echo)!.state.stagedVersion, isNull);
    expect(settings.get(SettingsRegistry.pluginIndexSequence), '13');
  });

  test('a new required permission waits for approval', () async {
    registry.files['v6.fpk'] = await _echoPackage(tmp, 'v6', [
      'version = "0.6.0"',
      'required = ["ui.screen", "hook.app-start", "hook.app-lifecycle", "notifications.post"]',
    ]);
    await publish(14, [entry('6')]);
    expect(await check(), 1);
    final state = manager.byId(_echo)!.state;
    expect((state.stagedVersion, state.stagedNeedsApproval), ('0.6.0', true));

    manager = await PluginManager.reopen(manager);
    final plugin = manager.byId(_echo)!;
    expect(
      (plugin.info.version, plugin.state.stagedVersion),
      ('0.4.0', '0.6.0'),
    );
    // the running version and the staged one both stay on disk
    expect(Directory(dir('0.4.0')).existsSync(), isTrue);
    expect(Directory(dir('0.6.0')).existsSync(), isTrue);
  });

  test('a check sooner than 12 h is skipped unless forced', () async {
    var now = DateTime.fromMillisecondsSinceEpoch(
      int.parse(settings.get(SettingsRegistry.pluginUpdateCheckedAt)),
    );
    await publish(15, [entry('5')]);
    expect(await updater(now: () => now).check(), 0);
    expect(await updater(now: () => now).check(force: true), 0);
    // 0.5.0 is older than the staged 0.6.0
    expect(manager.byId(_echo)!.state.stagedVersion, '0.6.0');
    now = now.add(const Duration(hours: 13));
    expect(await updater(now: () => now).check(), 0);
    expect(settings.get(SettingsRegistry.pluginIndexSequence), '15');
  });

  test('uninstalling removes the running and the staged version', () async {
    await manager.uninstall(_echo);
    expect(manager.byId(_echo), isNull);
    expect(Directory(dir('0.4.0')).existsSync(), isFalse);
    expect(Directory(dir('0.6.0')).existsSync(), isFalse);
  });

  test('an installed plugin still loads after the app data moved', () async {
    final installed = await manager.preview(registry.files['v1.fpk']!);
    await manager.install(installed, installed.optional.toSet());

    final moved = Directory(p.join(tmp.path, 'moved'))..createSync();
    Directory(
      p.join(tmp.path, 'plugins'),
    ).renameSync(p.join(moved.path, 'plugins'));
    manager = await PluginManager.open(
      isar: isar,
      appDir: moved,
      cacheDir: tmp,
      devInfo: DeviceInfo('test', '1', '1'),
      appVersion: '1.4.0',
      locale: 'en',
      headless: true,
      host: _Host(),
    );
    expect(manager.byId(_echo)!.running, isTrue);
  });

  test(
    'an app takes versions from its own line and more stable ones',
    () async {
      await publish(16, [
        entry('2', release: 'stable'),
        entry('3', release: 'beta'),
        entry('4', release: 'bleeding-edge'),
      ]);
      Future<(int, String?)> checkOn(ReleaseType release) async {
        final staged = await updater(release: release).check(force: true);
        return (staged, manager.byId(_echo)!.state.stagedVersion);
      }

      expect(await checkOn(ReleaseType.stable), (1, '0.2.0'));
      expect(await checkOn(ReleaseType.beta), (1, '0.3.0'));
      expect(await checkOn(ReleaseType.bleedingEdge), (1, '0.4.0'));
      // a newer version from a less stable line stays
      expect(await checkOn(ReleaseType.stable), (0, '0.4.0'));
    },
  );
}
