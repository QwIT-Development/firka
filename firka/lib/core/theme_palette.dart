import 'dart:async';

import 'package:firka_common/data/isar_writes.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/core/settings/setting.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/core/snowflake.dart';
import 'package:firka/core/theme_sync.dart';
import 'package:firka/ui/phone/screens/themes/builtin_theme_id.dart';
import 'package:firka/ui/phone/screens/themes/user_theme.dart';
import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/models/user_theme_model.dart';
import 'package:firka_common/ui/theme/grade_theme.dart';
import 'package:firka_common/ui/theme/theme_binary_format.dart';
import 'package:flutter/painting.dart';

/// the settings that hold a slot's light and dark color
(StringSetting, StringSetting) themeSlotSettings(ThemeColorSlot slot) {
  switch (slot) {
    case ThemeColorSlot.accent:
      return (
        SettingsRegistry.customAccentColorLight,
        SettingsRegistry.customAccentColorDark,
      );
    case ThemeColorSlot.background:
      return (
        SettingsRegistry.customBackgroundColorLight,
        SettingsRegistry.customBackgroundColorDark,
      );
    case ThemeColorSlot.card:
      return (
        SettingsRegistry.customCardColorLight,
        SettingsRegistry.customCardColorDark,
      );
    case ThemeColorSlot.button:
      return (
        SettingsRegistry.customButtonColorLight,
        SettingsRegistry.customButtonColorDark,
      );
    case ThemeColorSlot.secondary:
      return (
        SettingsRegistry.customSecondaryColorLight,
        SettingsRegistry.customSecondaryColorDark,
      );
    case ThemeColorSlot.textPrimary:
      return (
        SettingsRegistry.customTextColorLight,
        SettingsRegistry.customTextColorDark,
      );
    case ThemeColorSlot.textSecondary:
      return (
        SettingsRegistry.customTextSecondaryColorLight,
        SettingsRegistry.customTextSecondaryColorDark,
      );
    case ThemeColorSlot.textTertiary:
      return (
        SettingsRegistry.customTextTertiaryColorLight,
        SettingsRegistry.customTextTertiaryColorDark,
      );
    case ThemeColorSlot.shadowColor:
      return (
        SettingsRegistry.customShadowColorLight,
        SettingsRegistry.customShadowColorDark,
      );
    case ThemeColorSlot.success:
      return (
        SettingsRegistry.customSuccessColorLight,
        SettingsRegistry.customSuccessColorDark,
      );
    case ThemeColorSlot.warningAccent:
      return (
        SettingsRegistry.customWarningAccentColorLight,
        SettingsRegistry.customWarningAccentColorDark,
      );
    case ThemeColorSlot.warningText:
      return (
        SettingsRegistry.customWarningTextColorLight,
        SettingsRegistry.customWarningTextColorDark,
      );
    case ThemeColorSlot.warningCard:
      return (
        SettingsRegistry.customWarningCardColorLight,
        SettingsRegistry.customWarningCardColorDark,
      );
    case ThemeColorSlot.errorAccent:
      return (
        SettingsRegistry.customErrorAccentColorLight,
        SettingsRegistry.customErrorAccentColorDark,
      );
    case ThemeColorSlot.errorText:
      return (
        SettingsRegistry.customErrorTextColorLight,
        SettingsRegistry.customErrorTextColorDark,
      );
    case ThemeColorSlot.errorCard:
      return (
        SettingsRegistry.customErrorCardColorLight,
        SettingsRegistry.customErrorCardColorDark,
      );
  }
}

/// the grade color settings, grade 1 first, the order of the share format
final _gradeSettings = [
  SettingsRegistry.customGradeColor1,
  SettingsRegistry.customGradeColor2,
  SettingsRegistry.customGradeColor3,
  SettingsRegistry.customGradeColor4,
  SettingsRegistry.customGradeColor5,
];

/// the colors the app has right now as a share code: every slot, the grade
/// colors and both background gradients
String captureThemeCode(SettingsRepository settings) {
  Color read(StringSetting setting) =>
      settings.get(setting).toColorFromHexSetting();

  final bytes = ThemeBinaryFormat.encodeFullTheme(
    light: {
      for (final slot in ThemeColorSlot.values)
        slot: read(themeSlotSettings(slot).$1),
    },
    dark: {
      for (final slot in ThemeColorSlot.values)
        slot: read(themeSlotSettings(slot).$2),
    },
    gradeColors: [for (final setting in _gradeSettings) read(setting)],
    gradientLight: settings
        .get(SettingsRegistry.customBackgroundGradientLight)
        .toColorListFromHexSetting(),
    gradientDark: settings
        .get(SettingsRegistry.customBackgroundGradientDark)
        .toColorListFromHexSetting(),
  );
  return ThemeBinaryFormat.toBase64(bytes);
}

/// Puts the colors of a share code into the settings. Everything is written
/// quietly except the last one, so the app refreshes once and not forty times.
/// throws a [FormatException] when the code is not a theme.
Future<void> applyThemeCode(SettingsRepository settings, String code) async {
  final data = ThemeBinaryFormat.decodeFromBase64(code);
  final slots = data.toThemeSlots();

  for (final slot in ThemeColorSlot.values) {
    final (light, dark) = themeSlotSettings(slot);
    await settings.setSilently(light, slots.light[slot]!.toHexSetting());
    await settings.setSilently(dark, slots.dark[slot]!.toHexSetting());
  }
  for (var i = 0; i < _gradeSettings.length; i++) {
    await settings.setSilently(
      _gradeSettings[i],
      data.gradeColors[i].toHexSetting(),
    );
  }
  await settings.setSilently(
    SettingsRegistry.customBackgroundGradientLight,
    data.gradientLight.toHexSettingJson(),
  );
  await settings.set(
    SettingsRegistry.customBackgroundGradientDark,
    data.gradientDark.toHexSettingJson(),
  );
}

/// Writes the grade colors of a preset into the custom grade color settings,
/// so a custom theme picks up the preset the user scrolled to
Future<void> applyGradeColors(
  SettingsRepository settings,
  GradeThemeColors colors,
) async {
  final values = [
    colors.grade1,
    colors.grade2,
    colors.grade3,
    colors.grade4,
    colors.grade5,
  ];
  for (var i = 0; i < _gradeSettings.length - 1; i++) {
    await settings.setSilently(_gradeSettings[i], values[i].toHexSetting());
  }
  await settings.set(_gradeSettings.last, values.last.toHexSetting());
}

/// The most a theme color may let through, 60%. More and cards and buttons
/// turn into glass that the page shows through and nothing on them reads.
/// Shadows are meant to be faint and are left alone.
const minThemeAlpha = 0.4;

Color opaqueEnough(Color color) =>
    color.a < minThemeAlpha ? color.withValues(alpha: minThemeAlpha) : color;

/// Editing a built-in theme or someone else's shared theme saves the result
/// as a new own theme and selects it. The built-ins never change, and a
/// shared theme stays its owner's: edits to it would never reach the server,
/// and following the link would paint the owner's colors back over them.
/// Does nothing for an own theme.
Future<void> forkBuiltinTheme(SettingsRepository settings, String name) async {
  final id = settings.get(SettingsRegistry.selectedThemeId);
  if (!isBuiltinThemeId(id)) {
    final stored = await isarInit.userThemeModels.getByThemeId(id);
    if (stored == null || stored.origin != 'downloaded') return;
    name = stored.name;
  }
  final theme = UserTheme(
    id: Snowflake.nextId(),
    name: name,
    origin: ThemeOrigin.own,
    swatch: UserTheme.swatchFromAppStyle(),
    code: captureThemeCode(settings),
  );
  await isarWrite(
    () => isarInit.writeTxn(
      () => isarInit.userThemeModels.putByThemeId(theme.toModel()),
    ),
  );
  await settings.set(SettingsRegistry.selectedThemeId, theme.id);
}

/// Decodes [code] into the override map [buildStyleForBrightness] renders
/// from, so a theme can be previewed without writing it to the settings.
/// Keyed by [Setting.id]. Throws a [FormatException] when the code is not a
/// theme, same as [applyThemeCode].
Map<int, String> themeCodeOverrides(String code) {
  final data = ThemeBinaryFormat.decodeFromBase64(code);
  final slots = data.toThemeSlots();

  final overrides = <int, String>{};
  for (final slot in ThemeColorSlot.values) {
    final (light, dark) = themeSlotSettings(slot);
    overrides[light.id] = slots.light[slot]!.toHexSetting();
    overrides[dark.id] = slots.dark[slot]!.toHexSetting();
  }
  for (var i = 0; i < _gradeSettings.length; i++) {
    overrides[_gradeSettings[i].id] = data.gradeColors[i].toHexSetting();
  }
  overrides[SettingsRegistry.customBackgroundGradientLight.id] = data
      .gradientLight
      .toHexSettingJson();
  overrides[SettingsRegistry.customBackgroundGradientDark.id] = data
      .gradientDark
      .toHexSettingJson();
  return overrides;
}

/// writes the colors being edited back into the selected theme, so each theme
/// keeps its own. Nothing to do while a built-in theme is selected.
Future<void> saveActiveThemeCode(SettingsRepository settings) async {
  final id = settings.get(SettingsRegistry.selectedThemeId);
  if (isBuiltinThemeId(id)) return;

  final stored = await isarInit.userThemeModels.getByThemeId(id);
  if (stored == null) return;

  stored.code = captureThemeCode(settings);
  stored.swatchArgb = [
    for (final color in UserTheme.swatchFromAppStyle()) color.toARGB32(),
  ];
  await isarWrite(
    () =>
        isarInit.writeTxn(() => isarInit.userThemeModels.putByThemeId(stored)),
  );
  await pushThemeToServer(settings);
}

Timer? _saveTimer;

/// saves the selected theme a moment after the last change, dragging a slider
/// changes a color many times a second
void scheduleActiveThemeSave(SettingsRepository settings) {
  _saveTimer?.cancel();
  _saveTimer = Timer(
    const Duration(milliseconds: 300),
    () => saveActiveThemeCode(settings),
  );
}
