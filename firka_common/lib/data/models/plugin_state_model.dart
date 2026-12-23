import 'package:isar_community/isar.dart';

part 'plugin_state_model.g.dart';

/// What the app remembers about one installed plugin. The plugin runtime keeps none of
/// this itself; the app passes grants and settings in when it loads the plugin.
@collection
class PluginStateModel {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String pluginId;

  late String version;

  /// Where the package is extracted
  late String dir;

  /// A downloaded update waiting for the next cold start, or for approval
  String? stagedVersion;
  String? stagedDir;

  /// The staged update asks for permissions the user has not granted
  bool stagedNeedsApproval = false;

  /// The version that ran before the last promoted update, until the update
  /// has started once
  String? previousVersion;
  String? previousDir;

  /// Shipped inside the app; gets every permission it lists
  bool builtin = false;

  /// SHA-256 of the package the app shipped when it was last checked
  String? bundledHash;

  bool enabled = true;

  List<String> grants = [];

  /// `{key: WIT value JSON}` of settings that differ from the defaults
  String settingsJson = '{}';

  /// Versions that failed to start and are never installed again
  List<String> badVersions = [];
}
