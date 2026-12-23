import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka/routing/nav_layout.dart';
import 'package:firka_common/data/models/plugin_state_model.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:flutter_test/flutter_test.dart';

PluginScreen screen(String id, String screenId) => PluginScreen(
  LoadedPlugin(
    PluginInfo(
      id: id,
      name: '',
      version: '1.0.0',
      api: '1.0',
      category: '',
      dir: '',
      required_: const [],
      optional: const [],
      sensitive: const [],
      settings: const [],
      platforms: const [],
      screens: [ScreenInfo(id: screenId, title: '', icon: '')],
    ),
    PluginStateModel(),
  ),
  ScreenInfo(id: screenId, title: '', icon: ''),
);

void main() {
  const start = NavLayout.fallback;
  const home = CoreNav(NavItem.home),
      grades = CoreNav(NavItem.grades),
      timetable = CoreNav(NavItem.timetable),
      absences = CoreNav(NavItem.absences),
      settings = CoreNav(NavItem.settings);
  const plugin = PluginNav('a.b.c', 'x');
  final x = screen('a.b.c', 'x');

  test('a "Több" page dragged into the bar lands where it was dropped', () {
    final next = start.move(absences, toBar: true, index: 1)!;
    expect(next.bar, [home, absences, grades, timetable]);
    expect(next.more, isNot(contains(absences)));
  });

  test('a bar page dragged out goes into "Több"', () {
    final next = start.move(grades, toBar: false, index: 0)!;
    expect(next.bar, [home, timetable]);
    expect(next.more.first, grades);
  });

  test('pages are reordered within the bar', () {
    final next = start.move(timetable, toBar: true, index: 0)!;
    expect(next.bar, [timetable, home, grades]);
  });

  test('the bar holds four at most and never ends up empty', () {
    final full = start.move(absences, toBar: true, index: 3)!;
    expect(full.move(CoreNav(NavItem.messages), toBar: true, index: 0), isNull);

    final only = start
        .move(grades, toBar: false, index: 0)!
        .move(timetable, toBar: false, index: 0)!;
    expect(only.bar, [home]);
    expect(only.move(home, toBar: false, index: 0), isNull);
  });

  test('a hidden page brought into the bar is visible again', () {
    final hidden = NavLayout([home], [settings], {settings});
    final next = hidden.move(settings, toBar: true, index: 1)!;
    expect(next.hidden, isEmpty);
  });

  test('a stored layout with core names and a plugin entry round-trips', () {
    const json =
        '{"bar":["home","plugin:a.b.c/x"],"more":["settings"],"hidden":[]}';
    final layout = decodeNavLayout(json);
    expect(layout.bar, [home, plugin]);
    // Settings was there, the other app pages are added
    expect(layout.more.first, settings);
    expect(layout.more, hasLength(6));
    final saved = decodeNavLayout(encodeNavLayout(layout));
    expect(saved, layout);
    expect(encodeNavLayout(NavLayout.fallback), isNot(contains('plugin:')));
  });

  test('unknown names are dropped, a broken plugin key too', () {
    final layout = decodeNavLayout(
      '{"bar":["home","plugin:","plugin:a/","nope"],"more":[],"hidden":["nope"]}',
    );
    expect(layout.bar, [home]);
    expect(layout.hidden, isEmpty);
  });

  test('a layout without a bar falls back', () {
    expect(decodeNavLayout('{"bar":[],"more":[]}'), NavLayout.fallback);
  });

  test('plugin entries show only while their plugin runs', () {
    const gone = PluginNav('a.b.c', 'gone');
    final stored = NavLayout([home, plugin], [settings, gone], {gone});
    final off = stored.resolve([]);
    expect(off.bar, [home]);
    expect(off.shownMore, [settings]);
    expect(off.unavailable, [plugin, gone]);
    // Back where it was once the plugin runs again
    expect(stored.resolve([x]).bar, [home, plugin]);
    expect(stored.resolve([x]).hidden, {gone});
  });

  test(
    'a hidden screen stays hidden through edits while its plugin is off',
    () {
      final gone = const PluginNav('a.b.c', 'gone');
      final stored = NavLayout([home, plugin], [settings, gone], {gone});
      final edited = stored
          .resolve([])
          .move(settings, toBar: true, index: 0)!
          .move(home, toBar: false, index: 0)!;
      // What saveNavLayout stores and the next load sees
      final saved = decodeNavLayout(
        encodeNavLayout(
          NavLayout(edited.bar, [
            ...edited.more,
            ...edited.unavailable,
          ], edited.hidden),
        ),
      );
      expect(saved.hidden, {gone});
      expect(saved.resolve([x]).shownMore, isNot(contains(gone)));
    },
  );

  test('a screen not in the layout yet goes to the end of "Több"', () {
    final added = NavLayout.fallback.resolve([x, screen('d.e.f', 'y')]);
    expect(added.more.skip(NavLayout.fallback.more.length), [
      plugin,
      PluginNav('d.e.f', 'y'),
    ]);
    expect(added.bar, NavLayout.fallback.bar);
  });

  test('the bar is never left empty by a plugin switched off', () {
    const stored = NavLayout([home, plugin], [settings], {});
    expect(stored.resolve([]).bar, [home]);
    final withoutPlugin = stored
        .move(home, toBar: false, index: 0)!
        .resolve([]);
    expect(withoutPlugin.bar, [home]);
  });

  test('moving pages keeps the entries hidden for now', () {
    final next = NavLayout(
      [home],
      [settings],
      {},
      unavailable: const [plugin],
    ).move(settings, toBar: true, index: 0)!;
    expect(next.bar, [settings, home]);
    expect(next.unavailable, [plugin]);
  });
}
