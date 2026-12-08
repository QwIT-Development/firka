import 'package:firka_student_common/core/icon_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

void main() {
  test('catering subjects get food icons', () {
    expect(
      getIconTypeByName('A cukrászati termelés alapjai'),
      ClassIcon.pastry,
    );
    expect(getIconTypeByName('Szakácsképzés'), ClassIcon.cooking);
    expect(getIconTypeByName('Vendéglátás alapjai'), ClassIcon.hospitality);
  });

  test('food industry is food, not the engineering "ipar"', () {
    expect(getIconTypeByName('Élelmiszeripari ismeretek'), ClassIcon.nutrition);
  });

  test('the existing subjects keep their icons', () {
    expect(getIconTypeByName('Matematika'), ClassIcon.mathematics);
    expect(getIconTypeByName('Gépészet'), ClassIcon.mechanicalEngineering);
  });

  test('every subject of a catering school class gets an icon', () {
    const expected = {
      'A cukrászati termelés alapjai': ClassIcon.pastry,
      'A turisztikai és szálláshelyi tevékenység alapjai': ClassIcon.tourism,
      'A vendégtéri értékesítés alapjai': ClassIcon.hospitality,
      'Az ételkészítés alapjai': ClassIcon.cooking,
      'IKT a vendéglátásban': ClassIcon.it,
      'Munkavállalói ismeretek': ClassIcon.career,
      'Osztályfőnöki': ClassIcon.ofo,
      'Szakmai idegen nyelv (angol)': ClassIcon.language,
    };
    for (final entry in expected.entries) {
      expect(getIconTypeByName(entry.key), entry.value, reason: entry.key);
    }
  });

  test('an unknown subject shows a question mark', () {
    expect(getIconTypeByName('Valami teljesen új'), isNull);
    expect(getIconData(null), Majesticon.questionCircleSolid);
    expect(getMaterialIconData(ClassIcon.pizza), isNotNull);
    expect(getMaterialIconData(ClassIcon.mathematics), isNull);
  });
}
