import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:firka_api/firka_api.dart';
import 'package:firka_common/data/cache_manager.dart';
import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/models/class_group_cache_model.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:flutter/foundation.dart';
import 'package:isar_community/isar.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';

/// Keeps grades on the phone after the backend drops them, and moves them
/// between phones as a file. Grades are stored as [GradeRecord] JSON.
/// Version 1 files and stores hold KRÉTA's own JSON, from before backends
/// were pluggable, which the account's backend converts when read.
class GradeBackupService {
  static final _logger = Logger('GradeBackupService');
  static const _format = 'firka-grades';
  static const _version = 2;

  /// Serializes the read-modify-write of the store within this isolate.
  /// Other isolates are covered by [_Store.write] merging what is on disk.
  static Future<void> _queue = Future.value();

  static Future<T> _locked<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Adds the saved grades that are missing from [fresh], and saves [fresh]
  /// when an automatic save is due. Never throws: a broken backup must not
  /// break the grade sync.
  static Future<List<GradeRecord>> withSaved(
    CacheManager cache,
    List<GradeRecord> fresh,
  ) async {
    try {
      final store = await _locked(() async {
        final store = await _Store.load(cache.token);
        store.latest = fresh;

        final now = DateTime.now();
        if (Settings.gradeBackupAuto.value &&
            autoSaveDue(
              store.lastAutoSave,
              Settings.gradeBackupInterval.value,
              now,
            )) {
          _addKept(store.saved, fresh);
          store.lastAutoSave = now;
        }
        await store.write(cache.token);
        return store;
      });

      final freshUids = fresh.map((g) => g.uid).toSet();
      final freshContent = fresh.map(_contentKey).toSet();
      final missing = store.saved.values
          .where(
            (g) =>
                !freshUids.contains(g.uid) &&
                !freshContent.contains(_contentKey(g)),
          )
          .toList();
      if (missing.isEmpty) return fresh;

      final knownGroups = isarInit.classGroupCacheModels
          .filter()
          .group(cache.isCurrentClassGroup)
          .findAllSync()
          .map((c) => c.cacheKey)
          .toList();
      return [
        ...fresh,
        ...missing.map((g) => _inKnownClassGroup(cache, knownGroups, g)),
      ];
    } catch (e, st) {
      _logger.warning('Saved grades skipped', e, st);
      return fresh;
    }
  }

  /// Writes the saved and the current grades to a file the user picks.
  /// Returns false when the user cancelled.
  static Future<bool> export(TokenModel token) async {
    final store = await _locked(() => _Store.load(token));
    final grades = {...store.saved};
    _addKept(grades, store.latest);
    if (grades.isEmpty) throw StateError('No grades to export');

    final now = DateTime.now();
    final json = jsonEncode({
      'format': _format,
      'version': _version,
      'exportedAt': now.toIso8601String(),
      'grades': grades.values.map((g) => g.toJson()).toList(),
    });
    final day =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final path = await FilePicker.platform.saveFile(
      fileName: 'firka-jegyek-$day.json',
      bytes: utf8.encode(json),
    );
    return path != null;
  }

  /// Adds the grades of a file the user picks to the saved ones. Returns how
  /// many it read, or null when the user cancelled. Throws
  /// [FormatException] for a file that isn't an export.
  static Future<int?> import(TokenModel token) async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    final bytes = result?.files.singleOrNull?.bytes;
    if (bytes == null) return null;

    final grades = await parseExport(utf8.decode(bytes), _legacy(token));
    await _locked(() async {
      final store = await _Store.load(token);
      for (final grade in grades) {
        store.saved[grade.uid] = grade;
      }
      await store.write(token);
    });
    return grades.length;
  }

  static Future<List<GradeRecord>> Function(String) _legacy(TokenModel token) =>
      initData.backends.byId(token.backendId).legacyGrades;

  @visibleForTesting
  static Future<List<GradeRecord>> parseExport(
    String text,
    Future<List<GradeRecord>> Function(String json) legacy,
  ) {
    final json = jsonDecode(text);
    if (json is! Map ||
        json['format'] != _format ||
        json['grades'] is! List ||
        (json['version'] != 1 && json['version'] != _version)) {
      throw const FormatException('Not a Firka grade file');
    }
    final grades = (json['grades'] as List).whereType<Map<String, dynamic>>();
    return json['version'] == 1
        ? legacy(jsonEncode(grades.toList()))
        : Future.value(_parseAll(grades));
  }

  /// Drops the grades that don't parse
  static List<GradeRecord> _parseAll(Iterable<Map<String, dynamic>> grades) {
    final records = <GradeRecord>[];
    for (final g in grades) {
      try {
        records.add(GradeRecord.fromJson(g));
      } catch (_) {
        continue;
      }
    }
    return records;
  }

  /// Whether the last automatic save is older than the last checkpoint of
  /// [interval]. The checkpoints come after the semester and year-end grades
  /// are given, and before Kréta switches to the next school year.
  @visibleForTesting
  static bool autoSaveDue(
    DateTime? last,
    GradeBackupInterval interval,
    DateTime now,
  ) {
    if (last == null) return true;

    final checkpoint = switch (interval) {
      GradeBackupInterval.monthly => DateTime(now.year, now.month),
      GradeBackupInterval.semester => _lastCheckpoint(now, const [2, 7]),
      GradeBackupInterval.yearEnd => _lastCheckpoint(now, const [7]),
    };
    return last.isBefore(checkpoint);
  }

  static DateTime _lastCheckpoint(DateTime now, List<int> months) {
    for (var year = now.year; ; year--) {
      for (final month in months.reversed) {
        final checkpoint = DateTime(year, month);
        if (!checkpoint.isAfter(now)) return checkpoint;
      }
    }
  }

  /// Identifies a grade by what it says, for when the backend gives the same
  /// grade a new uid
  static String _contentKey(GradeRecord grade) => [
    grade.subject.uid,
    grade.createdAt.toUtc().toIso8601String(),
    grade.typeLabel,
    grade.numericValue,
    grade.textValue,
  ].join('|');

  /// Adds the grades the save settings keep. Year-end grades are always kept.
  static void _addKept(
    Map<String, GradeRecord> into,
    List<GradeRecord> grades,
  ) {
    for (final grade in grades) {
      final kept = switch (grade.period) {
        GradePeriod.yearEnd => true,
        GradePeriod.halfYear => Settings.gradeBackupHalfYear.value,
        GradePeriod.regular => Settings.gradeBackupAll.value,
      };
      if (kept) into[grade.uid] = grade;
    }
  }

  /// Grades only show in a class group of the current student, and an older
  /// or imported grade's class group may not be on this phone
  static GradeRecord _inKnownClassGroup(
    CacheManager cache,
    List<int> known,
    GradeRecord grade,
  ) {
    if (known.isEmpty || known.contains(cache.genCacheKey(grade.classGroup))) {
      return grade;
    }

    final id = known.first ^ cache.token.cacheSalt;
    return grade.withClassGroup(EntityRef('$id', id: id));
  }
}

class _Store {
  DateTime? lastAutoSave;
  final Map<String, GradeRecord> saved;

  /// What the backend returned last, for exporting while offline
  List<GradeRecord> latest;

  _Store(this.lastAutoSave, this.saved, this.latest);

  static Future<File> _file(TokenModel token) async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'grade_backup', '${token.key}.json'));
  }

  static Future<_Store> load(TokenModel token) async {
    final file = await _file(token);
    if (!await file.exists()) return _Store(null, {}, []);

    try {
      final json =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final last = json['lastAutoSave'] as String?;
      // stores written before backends were pluggable have no version
      final legacy = json['version'] == null;
      Future<List<GradeRecord>> parse(String key) {
        final grades = (json[key] as List).cast<Map<String, dynamic>>();
        return legacy
            ? GradeBackupService._legacy(token)(jsonEncode(grades))
            : Future.value(GradeBackupService._parseAll(grades));
      }

      final saved = await parse('saved');
      return _Store(last == null ? null : DateTime.parse(last), {
        for (final g in saved) g.uid: g,
      }, await parse('latest'));
    } catch (e, st) {
      // Kept aside rather than overwritten, so the grades in it can be
      // recovered by hand
      GradeBackupService._logger.severe('Grade backup unreadable', e, st);
      await file.rename('${file.path}.corrupt');
      return _Store(null, {}, []);
    }
  }

  Future<void> write(TokenModel token) async {
    final file = await _file(token);
    await file.parent.create(recursive: true);

    // Another isolate may have saved since this was loaded; saved grades only
    // grow, so what is on disk is merged in rather than overwritten
    final onDisk = await load(token);
    for (final entry in onDisk.saved.entries) {
      saved.putIfAbsent(entry.key, () => entry.value);
    }
    final disk = onDisk.lastAutoSave;
    if (disk != null && (lastAutoSave == null || disk.isAfter(lastAutoSave!))) {
      lastAutoSave = disk;
    }
    // Written aside and renamed, so a killed isolate never leaves half a
    // file; the name is unique as the background isolate may write too
    final tmp = File('${file.path}.${DateTime.now().microsecondsSinceEpoch}');
    await tmp.writeAsString(
      jsonEncode({
        'version': GradeBackupService._version,
        'lastAutoSave': lastAutoSave?.toIso8601String(),
        'saved': saved.values.map((g) => g.toJson()).toList(),
        'latest': latest.map((g) => g.toJson()).toList(),
      }),
    );
    await tmp.rename(file.path);
  }
}
