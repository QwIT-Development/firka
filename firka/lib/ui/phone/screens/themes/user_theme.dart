import "package:flutter/material.dart";

import "package:firka_common/data/models/user_theme_model.dart";
import "package:firka_common/ui/theme/core_theme.dart";
import "package:firka_common/ui/theme/grade_theme.dart";
import "package:firka_common/ui/theme/theme_binary_format.dart";

import "package:firka/ui/phone/screens/themes/builtin_theme_id.dart";
import "package:firka_common/ui/theme/style.dart";

enum ThemeOrigin { builtin, own, downloaded }

class UserTheme {
  final String id;
  String name;
  final ThemeOrigin origin;
  List<Color> swatch;

  /// the whole theme as a share code, see [UserThemeModel.code]
  String code;

  /// the server handle this theme is tied to, empty until it is shared or
  /// imported, see [UserThemeModel.shareId]
  String shareId;

  UserTheme({
    required this.id,
    required this.name,
    required this.origin,
    required this.swatch,
    this.code = '',
    this.shareId = '',
  });

  bool get isBuiltin => origin == ThemeOrigin.builtin || isBuiltinThemeId(id);
  bool get isOwn => origin == ThemeOrigin.own && !isBuiltinThemeId(id);
  bool get isDownloaded => origin == ThemeOrigin.downloaded;
  bool get canRename => isOwn;
  bool get canEdit => isOwn;
  bool get canDelete => !isBuiltin;

  /// a copy of someone else's shared theme, so it follows their edits
  bool get followsShare => isDownloaded && shareId.isNotEmpty;

  /// builtins can always be shared (the code is computed on the fly),
  /// custom themes can be shared once their code has been captured
  bool get canShare => isBuiltin || code.isNotEmpty;

  static List<Color> swatchFromCore(CoreTheme core, {bool isLight = true}) {
    final colors = core.forBrightness(isLight);
    return [colors.accent, colors.textPrimary, colors.background];
  }

  static List<Color> swatchFromAppStyle() {
    return [
      appStyle.colors.accent,
      appStyle.colors.textPrimary,
      appStyle.colors.background,
    ];
  }

  static UserTheme builtin(
    String displayName, {
    String coreId = defaultCoreThemeId,
    String gradeId = defaultGradeThemeId,
    bool isLight = true,
  }) {
    final core = resolveCore(coreId);
    final grade = resolveGrade(gradeId);
    return UserTheme(
      id: composeBuiltinThemeId(core.id, grade.id),
      name: displayName,
      origin: ThemeOrigin.builtin,
      swatch: swatchFromCore(core, isLight: isLight),
    );
  }

  factory UserTheme.fromModel(UserThemeModel model) {
    return UserTheme(
      id: model.themeId,
      name: model.name,
      origin: switch (model.origin) {
        "downloaded" => ThemeOrigin.downloaded,
        _ => ThemeOrigin.own,
      },
      swatch: model.swatchArgb.map(Color.new).toList(),
      code: model.code,
      shareId: model.shareId,
    );
  }

  UserThemeModel toModel() {
    return UserThemeModel()
      ..themeId = id
      ..name = name
      ..origin = switch (origin) {
        ThemeOrigin.downloaded => "downloaded",
        ThemeOrigin.own || ThemeOrigin.builtin => "own",
      }
      ..swatchArgb = swatch.map((c) => c.toARGB32()).toList()
      ..code = code
      ..shareId = shareId;
  }
}

class ThemeScreenArgs {
  final UserTheme theme;
  final Future<void> Function(String id) onUse;
  final Future<void> Function(String id) onDelete;
  final VoidCallback onChanged;

  const ThemeScreenArgs({
    required this.theme,
    required this.onUse,
    required this.onDelete,
    required this.onChanged,
  });
}

extension UserThemeShareExtension on UserTheme {
  /// for builtins the code is computed from the core+grade themes,
  /// for custom themes it comes from the stored code field
  String get shareCode {
    if (isBuiltin) {
      final (coreId, gradeId) = parseBuiltinThemeId(id);
      final core = resolveCore(coreId);
      final grade = resolveGrade(gradeId);
      final bytes = ThemeBinaryFormat.encodeCoreTheme(
        core,
        gradeColors: [
          grade.light.grade1,
          grade.light.grade2,
          grade.light.grade3,
          grade.light.grade4,
          grade.light.grade5,
        ],
      );
      return ThemeBinaryFormat.toBase64(bytes);
    }
    return code;
  }

  /// carries the whole theme so it imports with no network at all, plus the
  /// share id so the copy can follow the owner's later edits
  String get shareUrl {
    final url =
        "https://firka.app/theme?d=$shareCode&n=${Uri.encodeComponent(name)}";
    return shareId.isEmpty ? url : "$url&s=$shareId";
  }
}

extension ThemeShareCodeStringExtension on String {
  ({String code, String? name, String shareId}) parseThemeSharePayload() {
    final trimmed = trim();
    if (trimmed.startsWith('firka://') || trimmed.startsWith('http')) {
      final uri = Uri.tryParse(trimmed);
      if (uri != null) {
        return (
          code: uri.queryParameters['d'] ?? trimmed,
          name: uri.queryParameters['n'],
          shareId: uri.queryParameters['s'] ?? '',
        );
      }
    }
    return (code: trimmed, name: null, shareId: '');
  }

  ThemeBinaryData? tryDecodeThemeData() {
    try {
      final payload = parseThemeSharePayload();
      return ThemeBinaryFormat.decodeFromBase64(payload.code);
    } catch (_) {
      return null;
    }
  }
}
