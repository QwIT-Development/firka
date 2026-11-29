import "package:isar_community/isar.dart";

part "user_theme_model.g.dart";

@collection
class UserThemeModel {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String themeId;

  late String name;

  /// `own` or `downloaded`. Built-in is not persisted.
  late String origin;

  late List<int> swatchArgb;

  /// the whole theme as a share code: the slots, the grade colors and the
  /// gradients. empty for themes made before codes were stored.
  String code = "";

  /// the server handle this theme is tied to, empty until it is shared or
  /// imported. the owner keeps editing a shared theme and everyone holding
  /// the link follows along, so this is also what a copy refetches by.
  String shareId = "";

  UserThemeModel();
}
