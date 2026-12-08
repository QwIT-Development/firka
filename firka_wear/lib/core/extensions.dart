import 'package:firka_common/core/extensions.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';

extension LessonExtension on List<LessonCacheModel> {
  int getLessonNo(LessonCacheModel lesson) {
    return lesson.dailyNth ?? indexOf(lesson);
  }

  LessonCacheModel? getCurrentLesson(DateTime now) {
    return firstWhereOrNull(
      (lesson) => now.isAfter(lesson.start) && now.isBefore(lesson.end),
    );
  }

  /// The lesson that ended last, assuming the list is sorted by start.
  LessonCacheModel? getPrevLesson(DateTime now) {
    return reversed.firstWhereOrNull((lesson) => !lesson.end.isAfter(now));
  }

  LessonCacheModel? getNextLesson(DateTime now) {
    return firstWhereOrNull((lesson) => !lesson.start.isBefore(now));
  }

  /// Lessons of the days after [now], by day and in order: the rest of this
  /// week (Monday start), or the next school day when none is left.
  Map<DateTime, List<LessonCacheModel>> upcomingDays(DateTime now) {
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final weekEnd = DateTime(
      now.year,
      now.month,
      now.day + (DateTime.sunday - now.weekday) + 1,
    );
    final byDay = <DateTime, List<LessonCacheModel>>{};
    for (final l in this) {
      if (l.start.isBefore(tomorrow)) continue;
      final day = DateTime(l.start.year, l.start.month, l.start.day);
      byDay.putIfAbsent(day, () => []).add(l);
    }
    final days = byDay.keys.toList()..sort();
    var shown = days.where((d) => d.isBefore(weekEnd)).toList();
    if (shown.isEmpty && days.isNotEmpty) shown = [days.first];
    return {
      for (final d in shown)
        d: byDay[d]!..sort((a, b) => a.start.compareTo(b.start)),
    };
  }
}
