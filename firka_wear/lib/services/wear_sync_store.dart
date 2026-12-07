import 'dart:convert';
import 'dart:math';

import 'package:isar_community/isar.dart';

import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/models/grade_cache_model.dart';

import 'package:firka_wear/data/models/generic_cache_model.dart';
import 'package:firka_wear/data/models/token_model.dart';

/// Persists and loads synced data (timetable, grades, lastSyncAt) from the phone.
/// Uses [GenericCacheModel] for metadata, timetable (single JSON blob), and grades.
class WearSyncStore {
  WearSyncStore(this.isar);

  final Isar isar;

  List<LessonCacheModel> _timetable = [];
  List<GradeCacheModel> _grades = [];
  DateTime? _lastSyncAt;
  int _surpriseGrades = 0;

  List<LessonCacheModel> get timetable => List.unmodifiable(_timetable);
  List<GradeCacheModel> get grades => List.unmodifiable(_grades);
  DateTime? get lastSyncAt => _lastSyncAt;

  /// Grades the phone hides until they are revealed in its surprise screen.
  int get surpriseGrades => _surpriseGrades;

  /// True if we have no data or data is older than 1 hour.
  bool get needsSync {
    if (_lastSyncAt == null) return true;
    return DateTime.now().difference(_lastSyncAt!) > const Duration(hours: 1);
  }

  static int _genericCacheKey(int studentIdNorm, CacheId id) {
    return (studentIdNorm + (id.index + 1) * pow(10, 11)) as int;
  }

  Future<int?> _getStudentIdNorm() async {
    final token = await isar.tokenModels.where().findFirst();
    return token?.studentIdNorm;
  }

  Future<void> load() async {
    try {
      final studentIdNorm = await _getStudentIdNorm();
      if (studentIdNorm == null) return;

      final metadataKey = _genericCacheKey(
        studentIdNorm,
        CacheId.wearSyncMetadata,
      );
      final metadataCache = await isar.genericCacheModels.get(metadataKey);
      if (metadataCache?.cacheData != null) {
        final meta =
            jsonDecode(metadataCache!.cacheData!) as Map<String, dynamic>;
        _lastSyncAt = meta['lastSyncAt'] != null
            ? DateTime.parse(meta['lastSyncAt'] as String)
            : null;
        _surpriseGrades = meta['surpriseGrades'] as int? ?? 0;
      }

      final timetableKey = _genericCacheKey(
        studentIdNorm,
        CacheId.wearSyncTimetable,
      );
      final timetableCache = await isar.genericCacheModels.get(timetableKey);
      if (timetableCache?.cacheData != null) {
        final raw = jsonDecode(timetableCache!.cacheData!) as List<dynamic>;
        _timetable = raw
            .map(
              (e) => LessonCacheModel.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList();
      }

      final gradesKey = _genericCacheKey(studentIdNorm, CacheId.getGrades);
      final gradesCache = await isar.genericCacheModels.get(gradesKey);
      if (gradesCache?.cacheData != null) {
        final raw = jsonDecode(gradesCache!.cacheData!) as List<dynamic>;
        _grades = raw
            .map(
              (e) =>
                  GradeCacheModel.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
      }
    } catch (_) {}
  }

  Future<void> save({
    required DateTime? lastSyncAt,
    required List<LessonCacheModel> timetable,
    required List<GradeCacheModel> grades,
    required int surpriseGrades,
  }) async {
    final studentIdNorm = await _getStudentIdNorm();
    if (studentIdNorm == null) return;

    _lastSyncAt = lastSyncAt;
    _timetable = timetable;
    _grades = grades;
    _surpriseGrades = surpriseGrades;

    await isar.writeTxn(() async {
      final metadataKey = _genericCacheKey(
        studentIdNorm,
        CacheId.wearSyncMetadata,
      );
      await isar.genericCacheModels.put(
        GenericCacheModel()
          ..cacheKey = metadataKey
          ..cacheData = jsonEncode({
            'lastSyncAt': lastSyncAt?.toUtc().toIso8601String(),
            'surpriseGrades': surpriseGrades,
          }),
      );

      final timetableKey = _genericCacheKey(
        studentIdNorm,
        CacheId.wearSyncTimetable,
      );
      await isar.genericCacheModels.put(
        GenericCacheModel()
          ..cacheKey = timetableKey
          ..cacheData = jsonEncode(timetable.map((e) => e.toJson()).toList()),
      );

      final gradesKey = _genericCacheKey(studentIdNorm, CacheId.getGrades);
      await isar.genericCacheModels.put(
        GenericCacheModel()
          ..cacheKey = gradesKey
          ..cacheData = jsonEncode(grades.map((e) => e.toJson()).toList()),
      );
    });
  }

  /// Returns lessons that fall on [date] (compare by calendar day via lesson start).
  List<LessonCacheModel> getLessonsForDate(DateTime date) {
    final y = date.year;
    final m = date.month;
    final d = date.day;
    return _timetable
        .where(
          (l) => l.start.year == y && l.start.month == m && l.start.day == d,
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
  }
}
