import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';

/// [name] as it may be shown. In demo mode everyone is Domain Dávid.
String shownName(String name) =>
    Settings.demoMode.value && name.trim().isNotEmpty ? 'Domain Dávid' : name;

/// Anything else personal (school, address, birth date, ids) hidden in
/// demo mode.
String shownPrivate(String value) =>
    Settings.demoMode.value && value.trim().isNotEmpty ? '•••' : value;

/// Anything a teacher wrote that fits on one line: a message title, a test
/// or grade topic. Lorem ipsum in demo mode.
String shownText(String text) => Settings.demoMode.value && text.isNotEmpty
    ? 'Lorem ipsum dolor sit amet'
    : text;

/// A message or homework body as html, lorem ipsum in demo mode.
String shownHtml(String html) => Settings.demoMode.value
    ? '<p>Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do '
          'eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim '
          'ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut '
          'aliquip ex ea commodo consequat.</p>'
    : html;

/// A topic that may be missing, so the caller can fall back to the test's
/// or grade's kind, which is not the teacher's own words.
String? shownTopic(String? topic) => topic == null ? null : shownText(topic);
