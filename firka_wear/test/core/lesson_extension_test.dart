import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:firka_wear/core/extensions.dart';

LessonCacheModel _lesson(int startHour, int endHour, [int endMinute = 0]) {
  return LessonCacheModel()
    ..name = 'Matematika'
    ..start = DateTime(2026, 9, 8, startHour)
    ..end = DateTime(2026, 9, 8, endHour, endMinute);
}

void main() {
  final first = _lesson(8, 8, 45);
  final second = _lesson(9, 9, 45);
  final third = _lesson(10, 10, 45);
  final today = [first, second, third];

  test('the previous lesson is the one that ended last', () {
    final now = DateTime(2026, 9, 8, 9, 50);

    expect(today.getPrevLesson(now), same(second));
    expect(today.getNextLesson(now), same(third));
  });

  test('a break has both lessons at its exact edges', () {
    final atEnd = DateTime(2026, 9, 8, 8, 45);
    final atStart = DateTime(2026, 9, 8, 9);

    expect(today.getCurrentLesson(atEnd), isNull);
    expect(today.getPrevLesson(atEnd), same(first));
    expect(today.getNextLesson(atEnd), same(second));

    expect(today.getCurrentLesson(atStart), isNull);
    expect(today.getPrevLesson(atStart), same(first));
    expect(today.getNextLesson(atStart), same(second));
  });

  group('upcomingDays', () {
    LessonCacheModel at(int day, int hour) => LessonCacheModel()
      ..name = 'Matematika'
      ..start = DateTime(2026, 9, day, hour)
      ..end = DateTime(2026, 9, day, hour, 45);

    final todayLesson = at(8, 10);
    final thursdayLate = at(10, 10);
    final thursdayEarly = at(10, 8);
    final friday = at(11, 8);
    final monday = at(14, 8);
    final tuesday = at(15, 8);
    final timetable = [
      tuesday,
      todayLesson,
      thursdayLate,
      monday,
      friday,
      thursdayEarly,
    ];

    test('shows the rest of this week, each day in order', () {
      final days = timetable.upcomingDays(DateTime(2026, 9, 8, 9));

      expect(days.keys, [DateTime(2026, 9, 10), DateTime(2026, 9, 11)]);
      expect(days[DateTime(2026, 9, 10)], [thursdayEarly, thursdayLate]);
    });

    test('falls back to the next school day at the end of the week', () {
      final fridayEvening = DateTime(2026, 9, 11, 18);
      final sunday = DateTime(2026, 9, 13, 12);

      expect(timetable.upcomingDays(fridayEvening).keys, [
        DateTime(2026, 9, 14),
      ]);
      expect(timetable.upcomingDays(sunday).keys, [DateTime(2026, 9, 14)]);
    });
  });
}
