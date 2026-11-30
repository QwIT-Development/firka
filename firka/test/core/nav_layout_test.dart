import 'package:firka/routing/nav_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const start = NavLayout.fallback;

  test('a "Több" page dragged into the bar lands where it was dropped', () {
    final next = start.move(NavItem.absences, toBar: true, index: 1)!;
    expect(next.bar, [
      NavItem.home,
      NavItem.absences,
      NavItem.grades,
      NavItem.timetable,
    ]);
    expect(next.more, isNot(contains(NavItem.absences)));
  });

  test('a bar page dragged out goes into "Több"', () {
    final next = start.move(NavItem.grades, toBar: false, index: 0)!;
    expect(next.bar, [NavItem.home, NavItem.timetable]);
    expect(next.more.first, NavItem.grades);
  });

  test('pages are reordered within the bar', () {
    final next = start.move(NavItem.timetable, toBar: true, index: 0)!;
    expect(next.bar, [NavItem.timetable, NavItem.home, NavItem.grades]);
  });

  test('the bar holds four at most and never ends up empty', () {
    final full = start.move(NavItem.absences, toBar: true, index: 3)!;
    expect(full.move(NavItem.messages, toBar: true, index: 0), isNull);

    var only = start
        .move(NavItem.grades, toBar: false, index: 0)!
        .move(NavItem.timetable, toBar: false, index: 0)!;
    expect(only.bar, [NavItem.home]);
    expect(only.move(NavItem.home, toBar: false, index: 0), isNull);
  });

  test('a hidden page brought into the bar is visible again', () {
    const hidden = NavLayout([NavItem.home], [NavItem.settings], {
      NavItem.settings,
    });
    final next = hidden.move(NavItem.settings, toBar: true, index: 1)!;
    expect(next.hidden, isEmpty);
  });
}
