import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path_provider/path_provider.dart'
    show getApplicationDocumentsDirectory;

import 'package:firka/api/client/kreta_client.dart';
import 'package:firka/core/debug_helper.dart';
import 'package:firka/core/last_seen_helper.dart';
import 'package:firka/core/settings/settings_repository.dart';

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
Future<Map<String, dynamic>?> buildWearSyncPayload(KretaClient client) async {
  final (start, end) = getWearSyncTimetableRange();
  // Lessons only link to tests that are already cached. Without fresh tests
  // the cached ones still link, so a failure here must not stop the sync.
  try {
    await client.getTests();
  } catch (e) {
    if (isTokenExpired(e)) rethrow;
    debugPrint('[WearSync] Tests refresh failed: $e');
  }
  final lessons = await client.getLessons(start, end);
  final grades = await client.getGrades();
  final opened = LastSeenHelper.openedGrades(
    Settings.selectedAccountKey,
    grades,
  );
  final now = timeNow();
  final timetable = lessons.map((l) => l.toJson()).toList();
  final gradesJson = opened.map((g) => g.toJson()).toList();
  return {
    'lastSyncAt': now.toUtc().toIso8601String(),
    'timetable': timetable,
    'grades': gradesJson,
    'surpriseGrades': grades.length - opened.length,
  };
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
  final file = File(path);
  await file.writeAsString(jsonEncode(payload));
}
