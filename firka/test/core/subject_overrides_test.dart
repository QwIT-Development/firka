import 'package:firka_common/core/icon_helper.dart';
import 'package:firka_common/core/subject_overrides.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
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
}
