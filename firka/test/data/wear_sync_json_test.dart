import 'package:firka_common/core/icon_helper.dart';
import 'package:firka_common/data/models/grade_cache_model.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:firka_common/data/models/test_cache_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a lesson keeps its test on the way to the watch', () {
    final lesson = LessonCacheModel()
      ..name = 'Matematika'
      ..start = DateTime(2026, 9, 8, 8)
      ..end = DateTime(2026, 9, 8, 8, 45)
      ..state = 'Normal'
      ..type = 'TanitasiOra';
    lesson.test.value = TestCacheModel()
      ..topic = 'Törtek'
      ..method = 'írásbeli témazáró';

    final test = LessonCacheModel.fromJson(lesson.toJson()).test.value!;

    expect(test.topic, 'Törtek');
    expect(test.method, 'írásbeli témazáró');
  });

  test('a lesson without a test arrives without one', () {
    final lesson = LessonCacheModel()
      ..name = 'Matematika'
      ..start = DateTime(2026, 9, 8, 8)
      ..end = DateTime(2026, 9, 8, 8, 45)
      ..state = 'Normal'
      ..type = 'TanitasiOra';

    expect(LessonCacheModel.fromJson(lesson.toJson()).test.value, isNull);
  });

  test('a grade keeps its subject name on the way to the watch', () {
    final grade = GradeCacheModel()
      ..type = 'evkozi_jegy_ertekeles'
      ..valueType = 'Osztalyzat'
      ..writtenAt = DateTime(2026, 9, 8)
      ..numericValue = 5
      ..textValue = 'Jeles'
      ..teacherName = 'Kovács Anna';
    grade.subject.value = SubjectCacheModel()..name = 'Matematika';

    final subject = GradeCacheModel.fromJson(grade.toJson()).subject.value;

    expect(subject?.name, 'Matematika');
  });

  test('an excused lesson and its icon reach the watch and stay', () {
    final lesson = LessonCacheModel.fromJson({
      'start': DateTime(2026, 9, 8, 8).toIso8601String(),
      'end': DateTime(2026, 9, 8, 8, 45).toIso8601String(),
      'name': 'Matek',
      'state': 'Normal',
      'type': 'TanitasiOra',
      'icon': ClassIcon.physics.name,
      'excused': true,
    });

    expect(lesson.isExcused, isTrue);
    expect(lesson.icon, ClassIcon.physics);

    // The watch saves its lessons through the same json
    final saved = LessonCacheModel.fromJson(lesson.toJson());
    expect(saved.isExcused, isTrue);
    expect(saved.icon, ClassIcon.physics);
    expect(saved.name, 'Matek');
  });

  test('lessons from an older phone are not excused', () {
    final lesson = LessonCacheModel()
      ..name = 'Matematika'
      ..start = DateTime(2026, 9, 8, 8)
      ..end = DateTime(2026, 9, 8, 8, 45)
      ..state = 'Normal'
      ..type = 'TanitasiOra';
    final json = lesson.toJson()
      ..remove('excused')
      ..remove('icon');

    final back = LessonCacheModel.fromJson(json);
    expect(back.isExcused, isFalse);
    expect(back.icon, isNull);
  });
}
