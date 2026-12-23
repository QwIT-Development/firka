import 'package:firka_api/firka_api.dart';
import 'package:test/test.dart';

void main() {
  test('GradeRecord survives a JSON round trip', () {
    final grade = GradeRecord(
      uid: '123,Ertekeles',
      id: 123,
      recordedAt: DateTime(2026, 3, 4, 10, 15),
      createdAt: DateTime(2026, 3, 5, 8),
      subject: EntityRef('77', id: 77, name: 'Matematika'),
      classGroup: EntityRef('9', id: 9),
      typeLabel: 'Évközi jegy',
      valueKind: GradeValueKind.other,
      valueLabel: 'Szoveges',
      textValue: 'Kiváló',
      teacher: 'Teszt Tanár',
      period: GradePeriod.halfYear,
    );

    final back = GradeRecord.fromJson(grade.toJson());

    expect(back.uid, grade.uid);
    expect(back.id, 123);
    expect(back.id, isNot(stableIdOf(grade.uid)));
    expect(back.recordedAt, grade.recordedAt);
    expect(back.createdAt, grade.createdAt);
    expect(back.subject.id, 77);
    expect(back.subject.name, 'Matematika');
    expect(back.classGroup.id, 9);
    expect(back.topic, isNull);
    expect(back.modeLabel, isNull);
    expect(back.numericValue, isNull);
    expect(back.weightPercentage, isNull);
    expect(back.valueKind, GradeValueKind.other);
    expect(back.period, GradePeriod.halfYear);
    expect(back.textValue, 'Kiváló');
  });
}
