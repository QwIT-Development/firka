import 'package:firka_common/data/models/lesson_cache_model.dart';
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
}
