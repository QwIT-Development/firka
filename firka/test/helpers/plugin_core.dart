import 'dart:io';

import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:path/path.dart' as p;

/// The app opens the plugin runtime on start, so tests that run
/// initializeApp need the native library, built for the host
Future<void> loadPluginCore() async {
  // flutter test runs in firka/, the cargo workspace is the repo root
  final root = p.dirname(Directory.current.path);
  final build = await Process.run('cargo', [
    'build',
    '-p',
    'firka_plugin_core',
    '--features',
    'dev-root',
  ], workingDirectory: root);
  if (build.exitCode != 0) {
    throw StateError('cargo build failed:\n${build.stderr}');
  }
  await Plugins.loadLibrary(
    ExternalLibrary.open(p.join(root, 'target/debug/libfirka_plugin_core.so')),
  );
}
