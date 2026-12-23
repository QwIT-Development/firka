import 'dart:io';

import 'package:firka/app/app_state.dart';
import 'package:firka/app/initialization.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;

const kretaPluginId = 'app.firka.kreta_student';
const kretaPlatform = 'kreta_student';

Future<List<int>>? _package;

/// The dev-signed KRÉTA plugin, built by the plugins repo's package.sh the
/// first time a test process asks for it
Future<List<int>> kretaPluginPackage() async {
  return await (_package ??= _build());
}

Future<List<int>> _build() async {
  // tests run in firka/, the plugins repo sits next to the repo root
  final root = Directory.current.parent;
  final out = Directory.systemTemp.createTempSync('firka_kreta_plugin_');
  final pack = await Process.run('bash', [
    p.join('..', 'plugins', 'package.sh'),
    out.path,
  ], workingDirectory: root.path);
  final output = '${pack.stdout}\n${pack.stderr}';
  if (pack.exitCode != 0) {
    throw StateError('package.sh failed (${pack.exitCode}):\n$output');
  }
  Logger('KretaPluginTestHelper').info(output);
  return File(p.join(out.path, '$kretaPluginId.fpk')).readAsBytesSync();
}

/// Logs in against the mock KRÉTA server the way the app does: installs the
/// plugin when it is not running, then a password login through its backend.
/// [initializeApp] has to be done, the runtime is open from then on
Future<TokenModel> loginWithKretaPlugin({
  String username = 'student',
  String password = 'student',
}) async {
  final plugins = initData.plugins;
  // Tests clear Isar between runs, which drops the plugin's saved state
  // while the runtime still has it loaded
  if (plugins.byId(kretaPluginId)?.running != true) {
    final info = await plugins.preview(await kretaPluginPackage());
    await plugins.install(info, info.optional.toSet());
  }
  final backend = initData.backends.forPlatform(kretaPlatform);
  return TokenModel.fromSession(
    await backend.passwordLogin!.login(kretaPlatform, username, password),
  );
}

/// Saves [token] as the account to start with and starts the school client
Future<void> startWithToken(TokenModel token) async {
  final isar = initData.isar;
  await isar.writeTxn(() async {
    await isar.tokenModels.clear();
    await isar.tokenModels.put(token);
  });
  await initializeApp();
}
