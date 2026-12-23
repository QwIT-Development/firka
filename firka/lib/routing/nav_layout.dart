import 'dart:convert';

import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:flutter/foundation.dart';

/// A page that can sit in the bottom bar or in the "Több" panel.
enum NavItem { home, grades, timetable, absences, messages, account, settings }

extension NavItemBranch on NavItem {
  /// The shell branch of the page while it is in the bar. From "Több"
  /// every page is pushed over the whole screen with a back header.
  int get branch => switch (this) {
    NavItem.home => 0,
    NavItem.grades => 1,
    NavItem.timetable => 2,
    NavItem.absences => 3,
    NavItem.messages => 4,
    NavItem.account => 5,
    NavItem.settings => 6,
  };
}

/// The branches the shell has for the pages of the app itself
final navItemBranchCount = NavItem.values.length;

/// The plugin screens the shell has a branch for, by nav key, in branch
/// order after the app pages. [createAppRouter] fills it; plugins installed
/// later only open over the whole screen until the app starts again.
List<String> pluginBranchKeys = const [];

/// A page that can sit in the bottom bar or in the "Több" panel.
sealed class NavEntry {
  const NavEntry();

  /// How [Settings.navLayout] stores it: a [NavItem] name, so layouts saved
  /// before plugins keep loading, or `plugin:<id>/<screen>`.
  String get key;

  static NavEntry? parse(String key) {
    if (key.startsWith('plugin:')) {
      final (pluginId, screenId) = _splitPluginKey(key);
      return pluginId == null ? null : PluginNav(pluginId, screenId);
    }
    final item = NavItem.values.asNameMap()[key];
    return item == null ? null : CoreNav(item);
  }

  /// The branch of the shell a page in the bar is a tab of
  int get branch;
}

/// A page of the app itself.
final class CoreNav extends NavEntry {
  const CoreNav(this.item);

  final NavItem item;

  @override
  String get key => item.name;

  @override
  int get branch => item.branch;

  @override
  bool operator ==(Object other) => other is CoreNav && other.item == item;

  @override
  int get hashCode => item.hashCode;
}

/// A screen a plugin declares with the `ui.screen` permission.
final class PluginNav extends NavEntry {
  const PluginNav(this.pluginId, this.screenId);

  final String pluginId;
  final String screenId;

  @override
  String get key => 'plugin:$pluginId/$screenId';

  String get path => '/plugin/$pluginId/$screenId';

  @override
  int get branch => navItemBranchCount + pluginBranchKeys.indexOf(key);

  bool get inShell => pluginBranchKeys.contains(key);

  @override
  bool operator ==(Object other) =>
      other is PluginNav &&
      other.pluginId == pluginId &&
      other.screenId == screenId;

  @override
  int get hashCode => Object.hash(pluginId, screenId);
}

/// `plugin:<id>/<screen>` cut in two, the id null when malformed.
/// Both parts have to be non-empty.
(String?, String) _splitPluginKey(String key) {
  final body = key.substring('plugin:'.length);
  final slash = body.indexOf('/');
  if (slash < 0) return (null, '');
  final id = body.substring(0, slash);
  final screen = body.substring(slash + 1);
  return id.isEmpty || screen.isEmpty || screen.contains('/')
      ? (null, '')
      : (id, screen);
}

/// Which pages are in the bar and which in "Több", in order, and the "Több"
/// ones the user hid.
///
/// [unavailable] are entries the layout keeps but shows nowhere for now: a
/// plugin screen whose plugin is disabled or missing. It comes back where it
/// was once the plugin runs again.
class NavLayout {
  static const maxBar = 4;

  final List<NavEntry> bar;
  final List<NavEntry> more;
  final Set<NavEntry> hidden;
  final List<NavEntry> unavailable;

  const NavLayout(
    this.bar,
    this.more,
    this.hidden, {
    this.unavailable = const [],
  });

  static const fallback = NavLayout(
    [
      CoreNav(NavItem.home),
      CoreNav(NavItem.grades),
      CoreNav(NavItem.timetable),
    ],
    [
      CoreNav(NavItem.account),
      CoreNav(NavItem.messages),
      CoreNav(NavItem.absences),
      CoreNav(NavItem.settings),
    ],
    {},
  );

  List<NavEntry> get shownMore =>
      more.where((i) => !hidden.contains(i)).toList();

  /// The layout against the plugin screens that can be shown now: entries of
  /// plugins that are missing, disabled or lack `ui.screen` are taken out,
  /// and screens that are not in the layout yet go to the end of "Több".
  NavLayout resolve(Iterable<PluginScreen> screens) {
    final keys = {for (final s in screens) s.navKey};
    bool shown(NavEntry e) => e is CoreNav || keys.contains(e.key);
    final gone = [
      ...unavailable,
      for (final e in [...bar, ...more])
        if (!shown(e)) e,
    ];
    final visibleBar = bar.where(shown).toList();
    final visibleMore = more.where(shown).toList();
    for (final key in keys) {
      final entry = NavEntry.parse(key)!;
      if (!visibleBar.contains(entry) && !visibleMore.contains(entry)) {
        visibleMore.add(entry);
      }
    }
    // The bar is never left empty by a plugin switched off: the first page
    // of "Több" takes its place
    if (visibleBar.isEmpty) visibleBar.add(visibleMore.removeAt(0));
    return NavLayout(visibleBar, visibleMore, hidden, unavailable: gone);
  }

  /// [entry] taken out of where it is and put at [index] of the bar or of
  /// "Több". Null when that is not allowed: the bar holds at most [maxBar]
  /// and never ends up empty.
  NavLayout? move(NavEntry entry, {required bool toBar, required int index}) {
    final bar = [...this.bar]..remove(entry);
    final more = [...this.more]..remove(entry);
    final target = toBar ? bar : more;
    target.insert(index.clamp(0, target.length), entry);
    if (bar.isEmpty || bar.length > maxBar) return null;
    // A page brought into the bar is visible again
    final hidden = {...this.hidden}..remove(toBar ? entry : null);
    return NavLayout(
      bar,
      more,
      hidden,
      unavailable: [
        for (final e in unavailable)
          if (e != entry) e,
      ],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NavLayout &&
      listEquals(other.bar, bar) &&
      listEquals(other.more, more) &&
      setEquals(other.hidden, hidden) &&
      listEquals(other.unavailable, unavailable);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(bar),
    Object.hashAll(more),
    Object.hashAllUnordered(hidden),
    Object.hashAll(unavailable),
  );
}

/// The layout saved by [encodeNavLayout]. Unknown names, a page an older or
/// newer app version had, are dropped; a page added in an update goes to the
/// end of "Több".
NavLayout decodeNavLayout(String json) {
  try {
    final decoded = jsonDecode(json);
    if (decoded is Map) {
      List<NavEntry> items(String key) => [
        for (final n in (decoded[key] as List? ?? const []))
          ?NavEntry.parse(n as String),
      ];
      final bar = items('bar');
      final more = items('more');
      for (final item in NavItem.values) {
        final entry = CoreNav(item);
        if (!bar.contains(entry) && !more.contains(entry)) more.add(entry);
      }
      if (bar.isNotEmpty) return NavLayout(bar, more, items('hidden').toSet());
    }
  } catch (_) {}
  return NavLayout.fallback;
}

String encodeNavLayout(NavLayout layout) => jsonEncode({
  'bar': [for (final i in layout.bar) i.key],
  'more': [for (final i in layout.more) i.key],
  'hidden': [for (final i in layout.hidden) i.key],
});

/// Kept here so the bar and the panel redraw the moment it changes.
final navLayout = ValueNotifier<NavLayout>(
  decodeNavLayout(Settings.navLayout.value),
);

Future<void> saveNavLayout(NavLayout layout) async {
  // Entries kept for a plugin that is not running go back to the end of
  // "Több", so they are not lost with this save
  final stored = NavLayout(layout.bar, [
    ...layout.more,
    ...layout.unavailable,
  ], layout.hidden);
  navLayout.value = stored;
  await Settings.navLayout.set(encodeNavLayout(stored));
}

Future<void> toggleNavItemHidden(NavEntry entry) {
  final layout = navLayout.value;
  final hidden = {...layout.hidden};
  hidden.contains(entry) ? hidden.remove(entry) : hidden.add(entry);
  return saveNavLayout(
    NavLayout(layout.bar, layout.more, hidden, unavailable: layout.unavailable),
  );
}
