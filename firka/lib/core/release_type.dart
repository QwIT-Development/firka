import 'package:flutter/foundation.dart';

/// The release line the app was built from, least stable first
enum ReleaseType {
  bleedingEdge('bleeding-edge'),
  beta('beta'),
  stable('stable');

  const ReleaseType(this.id);

  /// As in the plugin index and in FIRKA_RELEASE_TYPE
  final String id;

  static ReleaseType parse(String id) => values.firstWhere((t) => t.id == id);

  /// Whether this app takes plugin versions published on [line]
  bool accepts(ReleaseType line) => line.index >= index;
}

// a release build without a type must not pull in unstable plugins
final releaseType = ReleaseType.parse(
  const String.fromEnvironment(
    'FIRKA_RELEASE_TYPE',
    defaultValue: kDebugMode ? 'bleeding-edge' : 'stable',
  ),
);
