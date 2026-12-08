import 'package:firka_common/core/extensions.dart';
import 'package:firka_student_common/core/icon_helper.dart';
import 'package:firka_student_common/core/subject_overrides.dart';
import 'package:kreta_student/data/models/subject_cache_model.dart';
import 'package:flutter_test/flutter_test.dart';

SubjectCacheModel _subject(int key, String name) => SubjectCacheModel()
  ..cacheKey = key
  ..name = name
  ..createdAt = DateTime(2026);

void main() {
  tearDown(subjectOverrides.clear);

  test('overrides survive an encode and load round trip', () {
    subjectOverrides[7] = SubjectOverride(
      name: 'Matek',
      teacher: 'Pista bácsi',
      icon: ClassIcon.physics,
      rounding: 0.3,
      notify: {SubjectNotify.grades: false},
    );

    loadSubjectOverrides(encodeSubjectOverrides());

    final o = subjectOverrides[7]!;
    expect(o.name, 'Matek');
    expect(o.teacher, 'Pista bácsi');
    expect(o.icon, ClassIcon.physics);
    expect(o.rounding, 0.3);
    expect(o.notifies(SubjectNotify.grades), isFalse);
    expect(o.notifies(SubjectNotify.lessons), isTrue);
  });

  test('a subject with nothing changed is left out of the saved json', () {
    subjectOverrides[1] = SubjectOverride();
    subjectOverrides[2] = SubjectOverride(
      notify: {SubjectNotify.lessons: true},
    );

    expect(encodeSubjectOverrides(), '{}');
  });

  test('display name and icon fall back to what KRÉTA gives', () {
    final math = _subject(3, 'matematika');
    expect(math.displayName, 'matematika');
    expect(math.displayIcon, getIconType(math));

    subjectOverrides[3] = SubjectOverride(name: 'Matek', icon: ClassIcon.art);
    expect(math.displayName, 'Matek');
    expect(math.displayIcon, ClassIcon.art);
    expect(math.displayTeacher('X'), 'X');
  });

  test('broken json leaves no overrides instead of throwing', () {
    subjectOverrides[9] = SubjectOverride(name: 'x');
    loadSubjectOverrides('not json');
    expect(subjectOverrides, isEmpty);
  });

  group('excusal', () {
    // 2026-09-07 and 09-14 are Mondays of different A/B weeks
    final mon = DateTime(2026, 9, 7, 8);
    final nextMon = DateTime(2026, 9, 14, 8);

    test('weekly slots cover the same time every week only', () {
      final e = SubjectExcusal(ExcusalKind.week, {SubjectExcusal.slot(mon)});
      expect(e.covers(mon), isTrue);
      expect(e.covers(nextMon), isTrue);
      expect(e.covers(DateTime(2026, 9, 8, 8)), isFalse);
      expect(e.covers(DateTime(2026, 9, 7, 9)), isFalse);
    });

    test('A/B slots cover only their own week', () {
      expect(mon.isAWeek(), isNot(nextMon.isAWeek()));
      final e = SubjectExcusal(ExcusalKind.abWeek, {
        SubjectExcusal.slot(nextMon, nextMon.isAWeek()),
      });
      expect(e.covers(nextMon), isTrue);
      expect(e.covers(mon), isFalse);
      expect(e.covers(DateTime(2026, 9, 28, 8)), isTrue);
    });

    test('the whole subject covers every lesson', () {
      const e = SubjectExcusal(ExcusalKind.subject);
      expect(e.covers(mon), isTrue);
      expect(e.covers(DateTime(2026, 12, 9, 13, 5)), isTrue);
    });

    test('survives an encode and load round trip', () {
      subjectOverrides[4] = SubjectOverride(
        excusal: SubjectExcusal(ExcusalKind.abWeek, {'A-1-8:00', 'B-3-9:10'}),
      );

      loadSubjectOverrides(encodeSubjectOverrides());

      final e = subjectOverrides[4]!.excusal!;
      expect(e.kind, ExcusalKind.abWeek);
      expect(e.slots, {'A-1-8:00', 'B-3-9:10'});
    });

    test('an unknown kind is dropped without losing the other overrides', () {
      loadSubjectOverrides(
        '{"7":{"name":"Matek","excusal":{"kind":"someday"}}}',
      );

      expect(subjectOverrides[7]!.name, 'Matek');
      expect(subjectOverrides[7]!.excusal, isNull);
    });
  });
}
