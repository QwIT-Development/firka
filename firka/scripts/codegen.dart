import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart' as yaml;

const _lockFileName = 'codegen-lock.yaml';
const _cacheFileName = '.codegen-cache.yaml';

void main() async {
  final root = _projectRoot();
  stdout.writeln(root);
  _cleanIos(root);
  var ran = false;

  if (_iconsOutOfDate(root)) {
    final inputs = _iconsInputs(root);
    final manifestFile = File(
      p.join(root, 'android/app/src/main/AndroidManifest.xml'),
    );
    String? manifestBackup;
    if (manifestFile.existsSync()) {
      manifestBackup = manifestFile.readAsStringSync();
    }
    late ProcessResult iconResult;
    try {
      stdout.writeln('Icons out of date, running flutter_launcher_icons...');
      iconResult = await Process.run(
        'dart',
        ['run', 'flutter_launcher_icons'],
        workingDirectory: root,
        runInShell: true,
      );
      if (iconResult.exitCode == 0) {
        _cleanIos(root);
        _updateLockWithHashes(root, 'icons', _computeHashes(root, inputs));
        ran = true;
      }
    } finally {
      if (manifestBackup != null) {
        manifestFile.writeAsStringSync(manifestBackup);
      }
    }
    if (iconResult.exitCode != 0) {
      stderr.write(iconResult.stderr);
      exit(iconResult.exitCode);
    }
  }

  final common = p.join(p.dirname(root), 'firka_common');
  if (_l10nOutOfDate(common)) {
    final inputs = _l10nInputs(common);
    stdout.writeln('l10n out of date, running flutter gen-l10n...');
    await _run('flutter', [
      'gen-l10n',
      '--template-arb-file',
      'app_hu.arb',
    ], common);
    _updateCacheWithHashes(common, 'l10n', _computeHashes(common, inputs));
    ran = true;
  }

  for (final pkg in ['firka_common', 'kreta_student']) {
    final dir = p.join(p.dirname(root), pkg);
    if (!_isarOutOfDate(dir)) continue;
    final inputs = _isarInputs(dir);
    final hashes = _computeHashes(dir, inputs);
    stdout.writeln(
      'Isar generated dart files in $pkg out of date or missing, running build_runner...',
    );
    await _run('dart', [
      'run',
      'build_runner',
      'build',
      '--delete-conflicting-outputs',
    ], dir);
    _updateCacheWithHashes(dir, 'isar', hashes);
    ran = true;
  }

  if (_splashOutOfDate(root)) {
    final inputs = _splashInputs(root);
    await _generateAndroid12SplashImage(root);
    stdout.writeln(
      'Splash out of date, running flutter_native_splash:create...',
    );
    await _run('dart', ['run', 'flutter_native_splash:create'], root);
    _cleanIos(root);
    _updateLockWithHashes(root, 'splash', _computeHashes(root, inputs));
    ran = true;
  }

  _cleanIos(root);

  if (!ran) {
    stdout.writeln('All generated files are up to date.');
  }
}

String _projectRoot() {
  final script = p.canonicalize(Platform.script.toFilePath());
  return p.canonicalize(p.dirname(p.dirname(script)));
}

String _lockPath(String root) => p.join(root, _lockFileName);
String _cachePath(String root) => p.join(root, _cacheFileName);

Map<String, Map<String, String>>? _readYamlFile(String filePath) {
  final file = File(filePath);
  if (!file.existsSync()) return null;
  try {
    final content = file.readAsStringSync();
    final decoded = yaml.loadYaml(content);
    if (decoded is! Map) return null;
    final result = <String, Map<String, String>>{};
    for (final entry in decoded.entries) {
      if (entry.value is! Map) continue;
      final inner = entry.value as Map;
      result[entry.key.toString()] = inner.map(
        (k, v) => MapEntry(
          Platform.isWindows ? k.toString().toLowerCase() : k.toString(),
          v?.toString() ?? '',
        ),
      );
    }
    return result;
  } catch (_) {
    return null;
  }
}

void _writeYamlFile(String filePath, Map<String, Map<String, String>> data) {
  final buf = StringBuffer();
  for (final stepEntry in data.entries) {
    buf.writeln('${stepEntry.key}:');
    for (final fileEntry in stepEntry.value.entries) {
      buf.writeln(
        '  "${_escapeYaml(fileEntry.key)}": "${_escapeYaml(fileEntry.value)}"',
      );
    }
  }
  File(filePath).writeAsStringSync(buf.toString());
}

Map<String, Map<String, String>>? _readLock(String root) =>
    _readYamlFile(_lockPath(root));

Map<String, Map<String, String>>? _readCache(String root) =>
    _readYamlFile(_cachePath(root));

String _escapeYaml(String s) =>
    s.replaceAll('\\', '\\\\').replaceAll('"', '\\"');

String _fileHash(File file) {
  final bytes = file.readAsBytesSync();
  final digest = sha256.convert(bytes);
  return digest.toString();
}

String _relativePath(String root, File file) {
  final rel = p.relative(file.path, from: root);
  final normalized = rel.replaceAll('\\', '/');
  return Platform.isWindows ? normalized.toLowerCase() : normalized;
}

bool _hashesMatch(
  String root,
  String stepName,
  List<File> inputs,
  Map<String, Map<String, String>>? lockOrCache,
) {
  if (lockOrCache == null || !lockOrCache.containsKey(stepName)) return false;
  final stepHashes = lockOrCache[stepName]!;
  for (final f in inputs) {
    final rel = _relativePath(root, f);
    final stored = stepHashes[rel];
    if (stored == null || stored != _fileHash(f)) return false;
  }
  if (stepHashes.length != inputs.length) return false;
  return true;
}

Map<String, String> _computeHashes(String root, List<File> inputs) {
  return {for (final f in inputs) _relativePath(root, f): _fileHash(f)};
}

void _updateLockWithHashes(
  String root,
  String stepName,
  Map<String, String> hashes,
) {
  final lock = _readLock(root) ?? <String, Map<String, String>>{};
  lock[stepName] = Map.from(hashes);
  _writeYamlFile(_lockPath(root), lock);
}

void _updateCacheWithHashes(
  String root,
  String stepName,
  Map<String, String> hashes,
) {
  final cache = _readCache(root) ?? <String, Map<String, String>>{};
  cache[stepName] = Map.from(hashes);
  _writeYamlFile(_cachePath(root), cache);
}

void _cleanIos(String root) {
  final iosDir = Directory(p.join(root, 'ios'));
  if (iosDir.existsSync()) {
    iosDir.deleteSync(recursive: true);
  }
}

List<File> _iconsInputs(String root) {
  final config = File(p.join(root, 'flutter_launcher_icons.yaml'));
  final pubspec = File(p.join(root, 'pubspec.yaml'));
  final imagePath = File(p.join(root, 'assets/images/logos/colored_logo.webp'));
  final monochrome = File(
    p.join(root, 'assets/images/logos/monochrome_logo.png'),
  );
  final background = File(
    p.join(root, 'assets/images/logos/colored_logo_without_mustache.png'),
  );
  final foreground = File(
    p.join(root, 'assets/images/logos/colored_logo_only_mustache.png'),
  );
  return [config, pubspec, imagePath, monochrome, background, foreground]
      .where((f) => f.existsSync())
      .map((f) => File(p.canonicalize(f.path)))
      .toList();
}

bool _iconsOutOfDate(String root) {
  final inputs = _iconsInputs(root);
  final output = File(
    p.join(
      root,
      'android/app/src/main/res/mipmap-anydpi-v26/launcher_icon.xml',
    ),
  );
  if (!output.existsSync()) return true;
  return !_hashesMatch(root, 'icons', inputs, _readLock(root));
}

List<File> _l10nInputs(String root) {
  final l10nDir = p.join(root, 'lib/l10n');
  final l10nYml = File(p.join(root, 'l10n.yml'));
  final arbs = Directory(l10nDir)
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.arb'))
      .map((f) => File(p.canonicalize(f.path)))
      .toList();
  return [l10nYml, ...arbs].where((f) => f.existsSync()).cast<File>().toList();
}

bool _l10nGeneratedFilesMissing(String root) {
  final l10nDir = p.join(root, 'lib/l10n');
  final mainOutput = File(p.join(l10nDir, 'app_localizations.dart'));
  if (!mainOutput.existsSync()) return true;
  final dir = Directory(l10nDir);
  if (!dir.existsSync()) return true;
  for (final file in dir.listSync().whereType<File>()) {
    if (file.path.endsWith('.arb')) {
      final base = p.basenameWithoutExtension(file.path);
      final genFile = File(
        p.join(
          l10nDir,
          '${base.replaceFirst("app_", "app_localizations_")}.dart',
        ),
      );
      if (!genFile.existsSync()) return true;
    }
  }
  return false;
}

bool _l10nOutOfDate(String root) {
  final inputs = _l10nInputs(root);
  if (_l10nGeneratedFilesMissing(root)) return true;
  return !_hashesMatch(root, 'l10n', inputs, _readCache(root));
}

List<File> _isarInputs(String root) {
  final modelsDir = p.join(root, 'lib/data/models');
  if (!Directory(modelsDir).existsSync()) return [];
  final list = <File>[];
  for (final entity in Directory(modelsDir).listSync()) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final content = entity.readAsStringSync();
    if (!content.contains("part '") || !content.contains('.g.dart')) continue;
    list.add(File(p.canonicalize(entity.path)));
  }
  return list;
}

bool _isarGeneratedFilesMissing(String root) {
  final inputs = _isarInputs(root);
  if (inputs.isEmpty) return false;
  final modelsDir = p.join(root, 'lib/data/models');
  for (final dartFile in inputs) {
    final baseName = p.basenameWithoutExtension(dartFile.path);
    final gFile = File(p.join(modelsDir, '$baseName.g.dart'));
    if (!gFile.existsSync()) return true;
  }
  return false;
}

bool _isarOutOfDate(String root) {
  final inputs = _isarInputs(root);
  if (inputs.isEmpty) return false;
  if (_isarGeneratedFilesMissing(root)) return true;
  return !_hashesMatch(root, 'isar', inputs, _readCache(root));
}

List<File> _splashInputs(String root) {
  final config = File(p.join(root, 'flutter_native_splash.yaml'));
  final splashImage = File(p.join(root, 'assets/images/logos/splash.png'));
  return [config, splashImage]
      .where((f) => f.existsSync())
      .map((f) => File(p.canonicalize(f.path)))
      .toList();
}

bool _splashOutOfDate(String root) {
  final inputs = _splashInputs(root);
  if (inputs.isEmpty) return false;
  final output = File(
    p.join(root, 'android/app/src/main/res/drawable/launch_background.xml'),
  );
  if (!output.existsSync()) return true;
  final splash12 = File(
    p.join(root, 'assets/images/logos/splash_android12.png'),
  );
  if (!splash12.existsSync()) return true;
  return !_hashesMatch(root, 'splash', inputs, _readLock(root));
}

Future<void> _generateAndroid12SplashImage(String root) async {
  const size = 960;
  const circleDiameter = 640.0;

  final splashPath = p.join(root, 'assets/images/logos/splash.png');
  final outPath = p.join(root, 'assets/images/logos/splash_android12.png');
  final splashFile = File(splashPath);
  if (!splashFile.existsSync()) return;

  final bytes = await splashFile.readAsBytes();
  final logo = img.decodeImage(bytes);
  if (logo == null) return;

  final scale = (circleDiameter / logo.width).clamp(0.0, 1.0);
  final scaleH = (circleDiameter / logo.height).clamp(0.0, 1.0);
  final s = scale < scaleH ? scale : scaleH;
  final w = (logo.width * s).round();
  final h = (logo.height * s).round();
  final resized = img.copyResize(logo, width: w, height: h);

  final canvas = img.Image(width: size, height: size, numChannels: 4);
  img.compositeImage(
    canvas,
    resized,
    dstX: (size - w) ~/ 2,
    dstY: (size - h) ~/ 2,
  );

  await File(outPath).writeAsBytes(img.encodePng(canvas));
  stdout.writeln(
    'Generated $outPath (960x960, logo fits in ${circleDiameter.toInt()}px circle).',
  );
}

Future<bool> _run(
  String executable,
  List<String> args,
  String workingDirectory,
) async {
  final result = await Process.run(
    executable,
    args,
    workingDirectory: workingDirectory,
    runInShell: true,
  );
  if (result.exitCode != 0) {
    stderr.write(result.stderr);
    exit(result.exitCode);
  }
  return true;
}
