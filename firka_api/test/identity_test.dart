import 'package:firka_api/firka_api.dart';
import 'package:test/test.dart';

void main() {
  test('stableIdOf matches FNV-1a 64 without the sign bit', () {
    expect(stableIdOf(''), 5472609002491880229);
    expect(stableIdOf('abc,123'), 1629134441271050939);
  });

  test('stableIdOf is never negative', () {
    for (final uid in ['', 'a', 'abc,123', 'ő', '0' * 300]) {
      expect(stableIdOf(uid), greaterThanOrEqualTo(0));
    }
  });

  test('EntityRef derives its id unless one is given', () {
    expect(EntityRef('x').id, stableIdOf('x'));
    expect(EntityRef('x', id: 5).id, 5);
  });
}
