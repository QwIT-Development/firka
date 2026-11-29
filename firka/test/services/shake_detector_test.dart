import 'package:firka/services/shake_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 11, 30, 13);
  DateTime at(int ms) => start.add(Duration(milliseconds: ms));

  late int shakes;
  late ShakeDetector detector;

  setUp(() {
    shakes = 0;
    detector = ShakeDetector(() => shakes++);
  });

  /// a hard jolt: the pull is far from gravity
  void jolt(int ms) => detector.handle(30, 20, 20, at(ms));

  test('a phone lying still is not a shake', () {
    for (var ms = 0; ms < 3000; ms += 20) {
      detector.handle(0, 0, 9.81, at(ms));
    }
    expect(shakes, 0);
  });

  test('three hard jolts within a second are a shake', () {
    jolt(0);
    jolt(300);
    jolt(600);
    expect(shakes, 1);
  });

  test('two jolts are not enough', () {
    jolt(0);
    jolt(300);
    expect(shakes, 0);
  });

  test('slow jolts are not a shake', () {
    jolt(0);
    jolt(700);
    jolt(1400);
    expect(shakes, 0);
  });

  test('samples of one jolt count once', () {
    jolt(0);
    jolt(20);
    jolt(40);
    jolt(60);
    expect(shakes, 0);
  });

  test('it does not fire again right after a shake', () {
    jolt(0);
    jolt(300);
    jolt(600);
    jolt(900);
    jolt(1200);
    jolt(1500);
    expect(shakes, 1);
    jolt(4000);
    jolt(4300);
    jolt(4600);
    expect(shakes, 2);
  });
}
