import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:kreta_student/data/cache_manager.dart';
import 'package:firka_common/data/database.dart';
import 'package:kreta_student/data/models/class_group_cache_model.dart';
import 'package:kreta_student/data/models/token_model.dart';
import 'package:flutter/foundation.dart';
import 'package:isar_community/isar.dart';
import 'package:kreta_student/kreta_student.dart';
import 'package:kreta_common/kreta_common.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';

/// Keeps grades on the phone after Kréta drops them, and moves them between
/// phones as a file. Grades are stored in Kréta's own JSON, so they go
/// through the same parsing as a fresh download.
class GradeBackupService {
  static final _logger = Logger('GradeBackupService');
  static const _format = 'firka-grades';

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
  static Future<List<Object?>> withSaved(
    CacheManager cache,
    List<Object?> fresh,
  ) async {
    try {
      final grades = fresh.whereType<Map<String, dynamic>>().toList();
      final store = await _locked(() async {
        final store = await _Store.load(cache.token);
        store.latest = grades;

        final now = DateTime.now();
        if (Settings.gradeBackupAuto.value &&
            autoSaveDue(
              store.lastAutoSave,
              Settings.gradeBackupInterval.value,
              now,
            )) {
          _addKept(store.saved, grades);
          store.lastAutoSave = now;
        }
        await store.write(cache.token);
        return store;
      });

      final freshUids = grades.map((g) => g['Uid']).toSet();
      final freshContent = grades.map(_contentKey).toSet();
      final missing = store.saved.values
          .where(
            (g) =>
                !freshUids.contains(g['Uid']) &&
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
      'version': 1,
      'exportedAt': now.toIso8601String(),
      'grades': grades.values.toList(),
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

    final grades = parseExport(utf8.decode(bytes));
    await _locked(() async {
      final store = await _Store.load(token);
      for (final grade in grades) {
        store.saved[grade['Uid'] as String] = grade;
      }
      await store.write(token);
    });
    return grades.length;
  }

  @visibleForTesting
  static List<Map<String, dynamic>> parseExport(String text) {
    final json = jsonDecode(text);
    if (json is! Map || json['format'] != _format || json['grades'] is! List) {
      throw const FormatException('Not a Firka grade file');
    }
    return (json['grades'] as List)
        .whereType<Map<String, dynamic>>()
        .where((g) => g['Uid'] is String && _parses(g))
        .toList();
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

  /// Identifies a grade by what it says, for when Kréta gives the same grade
  /// a new Uid
  static String _contentKey(Map<String, dynamic> grade) => [
    (grade['Tantargy'] as Map?)?['Uid'],
    grade['KeszitesDatuma'],
    (grade['Tipus'] as Map?)?['Uid'],
    grade['SzamErtek'],
    grade['SzovegesErtek'],
  ].join('|');

  static bool _parses(Map<String, dynamic> grade) {
    try {
      Grade.fromJson(grade);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Adds the grades the save settings keep. Year-end grades are always kept.
  static void _addKept(
    Map<String, Map<String, dynamic>> into,
    List<Map<String, dynamic>> grades,
  ) {
    for (final grade in grades) {
      final type = (grade['Tipus'] as Map?)?['Nev'] as String? ?? '';
      final kept =
          type.contains('evvegi') ||
          (type.contains('felevi')
              ? Settings.gradeBackupHalfYear.value
              : Settings.gradeBackupAll.value);
      final uid = grade['Uid'];
      if (kept && uid is String) into[uid] = grade;
    }
  }

  /// Grades only show in a class group of the current student, and an older
  /// or imported grade's class group may not be on this phone
  static Map<String, dynamic> _inKnownClassGroup(
    CacheManager cache,
    List<int> known,
    Map<String, dynamic> grade,
  ) {
    final group = grade['OsztalyCsoport'];
    if (known.isEmpty ||
        (group is Map<String, dynamic> &&
            known.contains(cache.genCacheKey(UidObj.fromJson(group))))) {
      return grade;
    }

    final id = known.first ^ cache.token.iss.hashCode;
    return {
      ...grade,
      'OsztalyCsoport': {'Uid': '$id'},
    };
  }
}

class _Store {
  DateTime? lastAutoSave;
  final Map<String, Map<String, dynamic>> saved;

  /// What Kréta returned last, for exporting while offline
  List<Map<String, dynamic>> latest;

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
      return _Store(last == null ? null : DateTime.parse(last), {
        for (final g in (json['saved'] as List).cast<Map<String, dynamic>>())
          g['Uid'] as String: g,
      }, (json['latest'] as List).cast<Map<String, dynamic>>());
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
        'lastAutoSave': lastAutoSave?.toIso8601String(),
        'saved': saved.values.toList(),
        'latest': latest,
      }),
    );
    await tmp.rename(file.path);
  }
}
