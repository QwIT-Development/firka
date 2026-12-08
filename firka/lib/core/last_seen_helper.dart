import "dart:convert";

import "package:firka/core/settings/settings_repository.dart";
import "package:firka/core/settings/settings_schema.dart";
import "package:kreta_student/data/last_seen.dart";
import "package:kreta_student/data/models/grade_cache_model.dart";

class LastSeenHelper {
  static const grades = "grades";
  static const homework = "homework";
  static const tests = "tests";
  static const omissions = "omissions";
  static const messages = "messages";

  /// Separate dedup namespace for the FCM wakeup notification pipeline
  /// (`NotificationDiffService`), distinct from the kinds above: those track
  /// what the user has manually *opened* in the UI (e.g. for the "surprise
  /// grades" reveal), which a background push must not silently mark as seen.
  static const notifGrades = "notif_grades";
  static const notifHomework = "notif_homework";
  static const notifTests = "notif_tests";
  static const notifAbsences = "notif_absences";
  static const notifLessons = "notif_lessons";
  static const notifLessonsCancelled = "notif_lessons_cancelled";
  static const notifLessonsSubstituted = "notif_lessons_substituted";
  static const notifMessages = "notif_messages";

  static Map<String, dynamic> _read() {
    try {
      final decoded = jsonDecode(Settings.lastSeen.value);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  static LastSeen? get(int accountKey, String kind) {
    final account = _read()["$accountKey"];
    if (account is! Map) return null;

    return LastSeen.parse(account[kind] as String?);
  }

  static List<GradeCacheModel> openedGrades(
    int accountKey,
    List<GradeCacheModel> grades,
  ) {
    if (!Settings.surpriseGrades.value) return grades;

    final seen = get(accountKey, LastSeenHelper.grades);
    if (seen == null) return grades;

    final hidden = LastSeen.newerThan(
      grades,
      seen,
    ).map((g) => g.cacheKey).toSet();

    return grades.where((g) => !hidden.contains(g.cacheKey)).toList();
  }

  static Future<void> set(int accountKey, String kind, LastSeen seen) async {
    final all = _read();
    final account = all["$accountKey"];
    final entry = account is Map
        ? Map<String, dynamic>.from(account)
        : <String, dynamic>{};

    entry[kind] = seen.toText();
    all["$accountKey"] = entry;

    await Settings.lastSeen.set(jsonEncode(all));
  }
}
