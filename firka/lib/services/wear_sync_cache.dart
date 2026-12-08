import 'dart:convert';
import 'package:firka_student_common/core/lesson_sync.dart';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path_provider/path_provider.dart'
    show getApplicationDocumentsDirectory;

import 'package:kreta_student/client/kreta_client.dart';
import 'package:firka_common/core/debug_helper.dart';
import 'package:firka/core/last_seen_helper.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:kreta_student/data/models/grade_cache_model.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:isar_community/isar.dart';

/// File name for the Wear OS sync cache written by the phone (Dart isolate or main).
const String wearSyncCacheFileName = 'wear_sync_cache.json';

/// Returns the 2-week range: Monday 00:00 of current week through Sunday 23:59 of next week.
(DateTime start, DateTime end) getWearSyncTimetableRange() {
  final now = timeNow();
  final mondayThisWeek = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(Duration(days: now.weekday - 1));
  final sundayNextWeek = mondayThisWeek
      .add(const Duration(days: 14))
      .subtract(const Duration(milliseconds: 1));
  return (mondayThisWeek, sundayNextWeek);
}

/// Builds the sync payload (same shape as init_data / sync_data): timetable (2 weeks) with each lesson's test, grades, lastSyncAt.
/// With surprise grades on, grades not revealed on the phone yet are left out
/// and only counted in surpriseGrades.
/// [fromCache] skips KRÉTA, for changes made on the phone only, like a
/// subject's rename or excusal, which must reach the watch even offline.
Future<Map<String, dynamic>?> buildWearSyncPayload(
  KretaClient client, {
  bool fromCache = false,
}) async {
  final (start, end) = getWearSyncTimetableRange();
  final List<LessonCacheModel> lessons;
  final List<GradeCacheModel> grades;
  // Data from the cache is as old as the last KRÉTA sync, and the watch asks
  // for a new one based on this
  String? lastSyncAt = timeNow().toUtc().toIso8601String();
  if (fromCache) {
    lessons =
        client.cache.getTimeTable().and().between(start, end).findAllSync()
          ..sort((a, b) => a.start.compareTo(b.start));
    grades = client.cache.getGrades().findAllSync();
    lastSyncAt = await _lastSyncAt();
  } else {
    // Lessons only link to tests that are already cached. Without fresh tests
    // the cached ones still link, so a failure here must not stop the sync.
    try {
      await client.getTests();
    } catch (e) {
      if (isTokenExpired(e)) rethrow;
      debugPrint('[WearSync] Tests refresh failed: $e');
    }
    lessons = await client.getLessons(start, end);
    grades = await client.getGrades();
  }
  final opened = LastSeenHelper.openedGrades(
    Settings.selectedAccountKey,
    grades,
  );
  final timetable = lessons.map((l) => l.toJson()).toList();
  final gradesJson = opened.map((g) => g.toJson()).toList();
  return {
    'lastSyncAt': lastSyncAt,
    'timetable': timetable,
    'grades': gradesJson,
    'surpriseGrades': grades.length - opened.length,
  };
}

/// When the cache file was last written from KRÉTA, null if never
Future<String?> _lastSyncAt() async {
  try {
    final file = File(await getWearSyncCachePath());
    if (!await file.exists()) return null;
    final cached = jsonDecode(await file.readAsString()) as Map;
    return cached['lastSyncAt'] as String?;
  } catch (_) {
    return null;
  }
}

/// Returns the full path for the Wear sync cache file.
Future<String> getWearSyncCachePath() async {
  final dir = await getApplicationDocumentsDirectory();
  return '${dir.path}/$wearSyncCacheFileName';
}

/// Writes the sync payload to the cache file at [path].
Future<void> writeWearSyncCache(
  String path,
  Map<String, dynamic> payload,
) async {
  // The phone's UI and its background isolate both write here while the
  // native sync service reads it, so it is only ever replaced whole
  final tmp = File('$path.${timeNow().microsecondsSinceEpoch}.tmp');
  try {
    await tmp.writeAsString(jsonEncode(payload));
    await tmp.rename(path);
  } catch (_) {
    if (await tmp.exists()) await tmp.delete();
    rethrow;
  }
}
