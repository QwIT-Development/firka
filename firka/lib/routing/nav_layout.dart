import 'dart:convert';

import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:flutter/foundation.dart';

/// A page that can sit in the bottom bar or in the "Több" panel.
enum NavItem { home, grades, timetable, absences, messages, account, settings }

extension NavItemBranch on NavItem {
  /// The shell branch of the page. Messages, account and settings are only
  /// opened as a tab from the bar, from "Több" they are pushed with a back
  /// header.
  int get branch => switch (this) {
    NavItem.home => 0,
    NavItem.grades => 1,
    NavItem.timetable => 2,
    NavItem.absences => 3,
    NavItem.messages => 4,
    NavItem.account => 5,
    NavItem.settings => 6,
  };

  bool get alwaysTab => branch < 4;
}

/// Which pages are in the bar and which in "Több", in order, and the "Több"
/// ones the user hid.
class NavLayout {
  static const maxBar = 4;

  final List<NavItem> bar;
  final List<NavItem> more;
  final Set<NavItem> hidden;

  const NavLayout(this.bar, this.more, this.hidden);

  static const fallback = NavLayout(
    [NavItem.home, NavItem.grades, NavItem.timetable],
    [NavItem.account, NavItem.messages, NavItem.absences, NavItem.settings],
    {},
  );

  List<NavItem> get shownMore =>
      more.where((i) => !hidden.contains(i)).toList();

  /// [item] taken out of where it is and put at [index] of the bar or of
  /// "Több". Null when that is not allowed: the bar holds at most [maxBar]
  /// and never ends up empty.
  NavLayout? move(NavItem item, {required bool toBar, required int index}) {
    final bar = [...this.bar]..remove(item);
    final more = [...this.more]..remove(item);
    final target = toBar ? bar : more;
    target.insert(index.clamp(0, target.length), item);
    if (bar.isEmpty || bar.length > maxBar) return null;
    // A page brought into the bar is visible again
    final hidden = {...this.hidden}..remove(toBar ? item : null);
    return NavLayout(bar, more, hidden);
  }

  @override
  bool operator ==(Object other) =>
      other is NavLayout &&
      listEquals(other.bar, bar) &&
      listEquals(other.more, more) &&
      setEquals(other.hidden, hidden);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(bar),
    Object.hashAll(more),
    Object.hashAllUnordered(hidden),
  );
}

NavLayout _read() {
  try {
    final decoded = jsonDecode(Settings.navLayout.value);
    if (decoded is Map) {
      final names = NavItem.values.asNameMap();
      List<NavItem> items(String key) => [
        for (final n in (decoded[key] as List? ?? const [])) ?names[n],
      ];
      final bar = items('bar');
      final more = items('more');
      // A page added in an update goes to the end of "Több"
      for (final item in NavItem.values) {
        if (!bar.contains(item) && !more.contains(item)) more.add(item);
      }
      if (bar.isNotEmpty) {
        return NavLayout(bar, more, items('hidden').toSet());
      }
    }
  } catch (_) {}
  return NavLayout.fallback;
}

/// Kept here so the bar and the panel redraw the moment it changes.
late final navLayout = ValueNotifier<NavLayout>(_read());

Future<void> saveNavLayout(NavLayout layout) async {
  navLayout.value = layout;
  await Settings.navLayout.set(
    jsonEncode({
      'bar': [for (final i in layout.bar) i.name],
      'more': [for (final i in layout.more) i.name],
      'hidden': [for (final i in layout.hidden) i.name],
    }),
  );
}

Future<void> toggleNavItemHidden(NavItem item) {
  final layout = navLayout.value;
  final hidden = {...layout.hidden};
  hidden.contains(item) ? hidden.remove(item) : hidden.add(item);
  return saveNavLayout(NavLayout(layout.bar, layout.more, hidden));
}
