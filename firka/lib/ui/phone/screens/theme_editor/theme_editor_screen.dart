import "dart:async";
import "dart:math" as math;

import "package:carousel_slider/carousel_slider.dart";
import "package:firka/app/app_state.dart";
import "package:firka/app/initialization.dart";
import "package:firka/core/bloc/theme_cubit.dart";
import "package:firka/core/extensions.dart";
import "package:firka/core/settings/setting.dart";
import "package:firka/core/settings/settings_repository.dart";
import "package:firka/core/settings/settings_schema.dart";
import "package:firka/ui/components/color_slider.dart";
import "package:firka/ui/components/firka_icon_button.dart";
import "package:firka/core/theme_palette.dart";
import "package:firka/ui/phone/screens/themes/preview/theme_preview_data.dart";
import "package:firka/ui/phone/screens/themes/preview/theme_preview_pages.dart";
import "package:firka/ui/shared/back_header.dart";
import "package:firka/ui/shared/firka_icon.dart";
import "package:firka/ui/theme/style.dart";
import "package:firka_common/ui/components/firka_card.dart";
import "package:firka_common/ui/theme/core_theme.dart";
import "package:firka_common/ui/theme/theme_binary_format.dart";
import "package:firka_common/ui/theme/style.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:majesticons_flutter/majesticons_flutter.dart";

enum _ThemeSlot {
  accent,
  background,
  card,
  button,
  secondary,
  text,
  textSecondary,
  textTertiary,
  shadow,
  success,
  warningAccent,
  warningText,
  warningCard,
  errorAccent,
  errorText,
  errorCard,
}

/// Warnings and errors come from the grade colors, so they are not picked
/// here on their own
const _alertSlots = {
  _ThemeSlot.warningAccent,
  _ThemeSlot.warningText,
  _ThemeSlot.warningCard,
  _ThemeSlot.errorAccent,
  _ThemeSlot.errorText,
  _ThemeSlot.errorCard,
};

enum _BrightnessMode { both, light, dark }

class ThemeEditorScreen extends StatefulWidget {
  final AppInitialization data;

  const ThemeEditorScreen(this.data, {super.key});

  @override
  State<ThemeEditorScreen> createState() => _ThemeEditorScreenState();
}

const _defaults = <_ThemeSlot, (Color light, Color dark)>{
  _ThemeSlot.accent: (Color(0xFFA7DC22), Color(0xFFA7DC22)),
  _ThemeSlot.background: (Color(0xFFFAFFF0), Color(0xFF0D1202)),
  _ThemeSlot.card: (Color(0xFFF3FBDE), Color(0xFF141905)),
  _ThemeSlot.button: (Color(0xFFFEFFFD), Color(0xFF20290B)),
  _ThemeSlot.secondary: (Color(0xFF6E8F1B), Color(0xFFCBEE71)),
  _ThemeSlot.text: (Color(0xFF394C0A), Color(0xFFEAF7CC)),
  _ThemeSlot.textSecondary: (Color(0xCC394C0A), Color(0xB3EAF7CC)),
  _ThemeSlot.textTertiary: (Color(0x80394C0A), Color(0x80EAF7CC)),
  _ThemeSlot.shadow: (Color(0x33647E22), Color(0x26CBEE71)),
  _ThemeSlot.success: (Color(0xFF92EA3B), Color(0xFF92EA3B)),
  _ThemeSlot.warningAccent: (Color(0xFFFFA046), Color(0xFFFFA046)),
  _ThemeSlot.warningText: (Color(0xFF8F531B), Color(0xFFF0B37A)),
  _ThemeSlot.warningCard: (Color(0xFFFAEBDC), Color(0xFF201203)),
  _ThemeSlot.errorAccent: (Color(0xFFFF54A1), Color(0xFFFF54A1)),
  _ThemeSlot.errorText: (Color(0xFF8F1B4F), Color(0xFFF59EC5)),
  _ThemeSlot.errorCard: (Color(0xFFFADCE9), Color(0xFF1E030F)),
};

const _defaultGradients = (
  light: [Color(0xFFFAFFF0), Color(0xFFE8F7C8)],
  dark: [Color(0xFF0D1202), Color(0xFF1A2405)],
);

/// delegates to [themeSlotSettings] via the matching [ThemeColorSlot]
(StringSetting, StringSetting) _settingsFor(_ThemeSlot slot) =>
    themeSlotSettings(ThemeColorSlot.values[slot.index]);

void _applySlotColor(FirkaColors colors, _ThemeSlot slot, Color color) {
  switch (slot) {
    case _ThemeSlot.accent:
      colors.accent = color;
      colors.a10p = color.withAlpha(0x1a);
      colors.a15p = color.withAlpha(0x26);
    case _ThemeSlot.background:
      colors.background = color;
      colors.background0p = color.withAlpha(0);
    case _ThemeSlot.card:
      colors.card = color;
      colors.cardTranslucent = color.withAlpha(0x80);
    case _ThemeSlot.button:
      colors.buttonSecondaryFill = color;
    case _ThemeSlot.secondary:
      colors.secondary = color;
      colors.buttonDisabledIcon = color.withAlpha(0x80);
    case _ThemeSlot.text:
      colors.textPrimary = color;
    case _ThemeSlot.textSecondary:
      colors.textSecondary = color;
    case _ThemeSlot.textTertiary:
      colors.textTertiary = color;
      colors.textTeritary = color;
    case _ThemeSlot.shadow:
      colors.shadowColor = color;
    case _ThemeSlot.success:
      colors.success = color;
    case _ThemeSlot.warningAccent:
      colors.warningAccent = color;
      colors.warning15p = color.withAlpha(0x26);
    case _ThemeSlot.warningText:
      colors.warningText = color;
    case _ThemeSlot.warningCard:
      colors.warningCard = color;
    case _ThemeSlot.errorAccent:
      colors.errorAccent = color;
      colors.error15p = color.withAlpha(0x26);
    case _ThemeSlot.errorText:
      colors.errorText = color;
    case _ThemeSlot.errorCard:
      colors.errorCard = color;
  }
}

class _ThemeEditorScreenState extends State<ThemeEditorScreen> {
  /// Nothing is being edited until a pill is picked, as in the design
  _ThemeSlot? _slot;

  /// "Téma": one seed color the whole palette is generated from
  bool _seedMode = false;

  /// Whether the strip shows the single slots or just "Saját színek"
  bool _customOpen = false;
  String? _seedCode;

  /// Dragging only moves the preview, the colors are written once the
  /// finger stops, since every write rebuilds the whole app theme
  Timer? _saveTimer;
  Future<void> Function()? _pendingSave;
  final _pillKeys = <Object?, GlobalKey>{};
  Object? _scrolledTo;
  _BrightnessMode _mode = _BrightnessMode.both;
  int _bgStopIndex = 0;
  late HSVColor _hsv;
  late final ThemePreviewData _preview;

  // The app's real brightness before this screen started overriding
  // `appStyle` for live preview — used as the reference for "both" mode,
  // and restored when leaving the screen.
  late final bool _originalIsLight;

  final _hexController = TextEditingController();
  bool _hexFocused = false;

  SettingsRepository get _settings => widget.data.settings;

  @override
  void initState() {
    super.initState();
    _originalIsLight = appStyle.isLight;
    _preview = ThemePreviewData.build();
    _hsv = HSVColor.fromColor(appStyle.colors.accent);
    _syncHexField();
    _refreshPreviewStyle();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    unawaited(_pendingSave?.call());
    initTheme(widget.data);
    _hexController.dispose();
    super.dispose();
  }

  bool get _previewIsLight => switch (_mode) {
    _BrightnessMode.light => true,
    _BrightnessMode.dark => false,
    _BrightnessMode.both => _originalIsLight,
  };

  List<Color> _currentGradient({required bool isLightSource}) {
    final raw = _settings.get(
      isLightSource
          ? SettingsRegistry.customBackgroundGradientLight
          : SettingsRegistry.customBackgroundGradientDark,
    );
    final list = raw.toColorListFromHexSetting();
    if (list.isNotEmpty) return list;
    return isLightSource
        ? List<Color>.from(_defaultGradients.light)
        : List<Color>.from(_defaultGradients.dark);
  }

  List<Color> _gradientForMode(_BrightnessMode mode) {
    switch (mode) {
      case _BrightnessMode.light:
        return _currentGradient(isLightSource: true);
      case _BrightnessMode.dark:
        return _currentGradient(isLightSource: false);
      case _BrightnessMode.both:
        return _currentGradient(isLightSource: _originalIsLight);
    }
  }

  // Rebuilds the global `appStyle` for whichever brightness is currently
  // being previewed, patching in the *live* (possibly not-yet-persisted)
  // slot color so the preview always reflects what's on screen, not just
  // what's already saved.
  void _refreshPreviewStyle() {
    final isLight = _previewIsLight;
    if (_seedMode && _seedCode != null) {
      appStyle = buildStyleForBrightness(
        isLight,
        isCustomTheme: true,
        forceCustomColors: true,
        colorOverrides: themeCodeOverrides(_seedCode!),
      );
      return;
    }
    final style = buildStyleForBrightness(isLight, isCustomTheme: true);
    final slot = _slot;
    if (slot != null) {
      final editingLight = _mode != _BrightnessMode.dark;
      if (_mode == _BrightnessMode.both || editingLight == isLight) {
        if (slot == _ThemeSlot.background) {
          final stops = List<Color>.from(
            _currentGradient(isLightSource: isLight),
          );
          if (_bgStopIndex < stops.length) {
            stops[_bgStopIndex] = _hsv.toColor();
          } else {
            stops.add(_hsv.toColor());
          }
          style.colors.backgroundGradient = stops;
          if (stops.isNotEmpty) {
            style.colors.background = stops.first;
            style.colors.background0p = stops.first.withAlpha(0);
          }
        } else {
          _applySlotColor(style.colors, slot, _hsv.toColor());
        }
      }
    }
    appStyle = style;
  }

  void _popAndRestore() {
    initTheme(widget.data);
    context.pop();
  }

  Color _currentColor(_ThemeSlot slot, {required bool isLightSource}) {
    final (light, dark) = _settingsFor(slot);
    final raw = _settings.get(isLightSource ? light : dark);
    return raw.toColorFromHexSetting();
  }

  Color _colorForSlotAndMode(_ThemeSlot slot, _BrightnessMode mode) {
    if (slot == _ThemeSlot.background) {
      final stops = _gradientForMode(mode);
      final idx = _bgStopIndex.clamp(0, math.max(0, stops.length - 1)).toInt();
      return stops.isNotEmpty
          ? stops[idx]
          : _defaults[_ThemeSlot.background]!.$1;
    }
    final light = _currentColor(slot, isLightSource: true);
    final dark = _currentColor(slot, isLightSource: false);
    switch (mode) {
      case _BrightnessMode.light:
        return light;
      case _BrightnessMode.dark:
        return dark;
      case _BrightnessMode.both:
        return light == dark
            ? light
            : _currentColor(slot, isLightSource: _originalIsLight);
    }
  }

  void _syncHexField() {
    if (!_hexFocused) {
      final color = _hsv.toColor();
      final hex = color.toHexSetting();
      _hexController.text =
          (color.a >= 1.0 ? hex.substring(4) : hex.substring(2)).toUpperCase();
    }
  }

  /// The default Firka theme turned to [seed]'s hue and saturation, with
  /// the grade colors kept as they are, as a share code. Firka's own accent
  /// gives back the default theme, a fuller color a more colorful one.
  String _seedThemeCode(Color seed) {
    final base = ThemeBinaryFormat.decode(
      ThemeBinaryFormat.encodeCoreTheme(firkaCore, gradeColors: _gradeColors()),
    ).toThemeSlots();
    final from = HSLColor.fromColor(firkaCore.dark.accent);
    final to = HSLColor.fromColor(seed);
    final hueShift = to.hue - from.hue;
    final satScale = from.saturation == 0
        ? 1.0
        : to.saturation / from.saturation;
    // Warnings, errors and success keep their own meaning
    const fixed = {
      ThemeColorSlot.success,
      ThemeColorSlot.warningAccent,
      ThemeColorSlot.warningText,
      ThemeColorSlot.warningCard,
      ThemeColorSlot.errorAccent,
      ThemeColorSlot.errorText,
      ThemeColorSlot.errorCard,
    };
    Map<ThemeColorSlot, Color> turn(Map<ThemeColorSlot, Color> slots) => {
      for (final e in slots.entries)
        e.key: e.key == ThemeColorSlot.accent
            ? seed.withValues(alpha: e.value.a)
            : fixed.contains(e.key)
            ? e.value
            : () {
                final c = HSLColor.fromColor(e.value);
                return c
                    .withHue((c.hue + hueShift) % 360)
                    .withSaturation((c.saturation * satScale).clamp(0.0, 1.0))
                    .toColor();
              }(),
    };
    return ThemeBinaryFormat.toBase64(
      ThemeBinaryFormat.encodeFullTheme(
        light: turn(base.light),
        dark: turn(base.dark),
        gradeColors: _gradeColors(),
      ),
    );
  }

  List<Color> _gradeColors() => [
    for (final setting in [
      SettingsRegistry.customGradeColor1,
      SettingsRegistry.customGradeColor2,
      SettingsRegistry.customGradeColor3,
      SettingsRegistry.customGradeColor4,
      SettingsRegistry.customGradeColor5,
    ])
      _settings.get(setting).toColorFromHexSetting(),
  ];

  Future<void> _saveSeed() async {
    final code = _seedCode;
    if (code == null) return;
    await applyThemeCode(_settings, code);
    await forkBuiltinTheme(_settings, widget.data.l10n.s_c_themes_own_label);
  }

  void _scheduleSave(Future<void> Function() save) {
    _saveTimer?.cancel();
    _pendingSave = save;
    _saveTimer = Timer(const Duration(milliseconds: 300), _flushSave);
  }

  /// Writes what is waiting, so anything reading the settings next sees the
  /// colors on screen
  Future<void> _flushSave() async {
    _saveTimer?.cancel();
    final save = _pendingSave;
    _pendingSave = null;
    if (save == null) return;
    await save();
    if (!mounted) return;
    setState(() {});
    context.read<ThemeCubit>().refresh();
  }

  /// The preview follows the sliders at once, the forty-odd settings are
  /// written once the user stops dragging
  void _applySeed(HSVColor hsv) {
    setState(() {
      _hsv = hsv;
      _seedCode = _seedThemeCode(hsv.toColor());
    });
    _syncHexField();
    _scheduleSave(_saveSeed);
  }

  Future<void> _selectSeed() async {
    await _flushSave();
    if (!mounted) return;
    setState(() {
      _seedMode = !_seedMode;
      _slot = null;
      if (_seedMode) {
        _hsv = HSVColor.fromColor(appStyle.colors.accent).withValue(1);
      }
      _refreshPreviewStyle();
    });
    _syncHexField();
  }

  void _openCustom() {
    setState(() => _customOpen = true);
    _selectSlot(_ThemeSlot.accent);
  }

  void _applyHsv(HSVColor hsv) {
    if (_seedMode) return _applySeed(hsv);
    final slot = _slot;
    if (slot == null) return;
    // a typed in hex can be clearer than the slider allows
    if (slot != _ThemeSlot.shadow && hsv.alpha < minThemeAlpha) {
      hsv = hsv.withAlpha(minThemeAlpha);
    }

    setState(() => _hsv = hsv);
    _syncHexField();
    final mode = _mode;
    final stopIndex = _bgStopIndex;
    _scheduleSave(() => _saveSlot(slot, mode, stopIndex, hsv.toColor()));
  }

  Future<void> _saveSlot(
    _ThemeSlot slot,
    _BrightnessMode mode,
    int stopIndex,
    Color color,
  ) async {
    final hex = color.toHexSetting();

    if (slot == _ThemeSlot.background) {
      Future<void> updateForSource(bool isLightSource) async {
        final setting = isLightSource
            ? SettingsRegistry.customBackgroundGradientLight
            : SettingsRegistry.customBackgroundGradientDark;
        final stops = List<Color>.from(
          _currentGradient(isLightSource: isLightSource),
        );
        final idx = stopIndex.clamp(0, math.max(0, stops.length - 1)).toInt();
        if (stops.isNotEmpty) {
          stops[idx] = color;
        } else {
          stops.add(color);
        }
        await _settings.set(setting, stops.toHexSettingJson());
        if (idx == 0) {
          final colorSetting = isLightSource
              ? SettingsRegistry.customBackgroundColorLight
              : SettingsRegistry.customBackgroundColorDark;
          await _settings.set(colorSetting, hex);
        }
      }

      switch (mode) {
        case _BrightnessMode.both:
          await updateForSource(true);
          await updateForSource(false);
        case _BrightnessMode.light:
          await updateForSource(true);
        case _BrightnessMode.dark:
          await updateForSource(false);
      }
    } else {
      final (light, dark) = _settingsFor(slot);
      switch (mode) {
        case _BrightnessMode.both:
          await _settings.set(light, hex);
          await _settings.set(dark, hex);
        case _BrightnessMode.light:
          await _settings.set(light, hex);
        case _BrightnessMode.dark:
          await _settings.set(dark, hex);
      }
    }

    await forkBuiltinTheme(_settings, widget.data.l10n.s_c_themes_own_label);
  }

  Future<void> _selectSlot(_ThemeSlot slot) async {
    await _flushSave();
    if (!mounted) return;
    setState(() {
      _seedMode = false;
      if (_slot == slot) {
        _slot = null;
        _refreshPreviewStyle();
        return;
      }
      _slot = slot;
      if (slot == _ThemeSlot.background) {
        final stops = _gradientForMode(_mode);
        _bgStopIndex = _bgStopIndex
            .clamp(0, math.max(0, stops.length - 1))
            .toInt();
      }
      _hsv = HSVColor.fromColor(_colorForSlotAndMode(slot, _mode));
      _refreshPreviewStyle();
    });
    _syncHexField();
  }

  Future<void> _selectMode(_BrightnessMode mode) async {
    await _flushSave();
    if (!mounted) return;
    setState(() {
      _mode = mode;
      final slot = _slot;
      if (slot != null) {
        if (slot == _ThemeSlot.background) {
          final stops = _gradientForMode(mode);
          _bgStopIndex = _bgStopIndex
              .clamp(0, math.max(0, stops.length - 1))
              .toInt();
        }
        _hsv = HSVColor.fromColor(_colorForSlotAndMode(slot, mode));
      }
      _refreshPreviewStyle();
    });
    _syncHexField();
  }

  Future<void> _addGradientStop() async {
    await _flushSave();
    Future<void> addForSource(bool isLightSource) async {
      final setting = isLightSource
          ? SettingsRegistry.customBackgroundGradientLight
          : SettingsRegistry.customBackgroundGradientDark;
      final stops = List<Color>.from(
        _currentGradient(isLightSource: isLightSource),
      );
      final lastColor = stops.isNotEmpty
          ? stops.last
          : (isLightSource
                ? _defaultGradients.light.last
                : _defaultGradients.dark.last);
      stops.add(lastColor);
      await _settings.set(setting, stops.toHexSettingJson());
    }

    switch (_mode) {
      case _BrightnessMode.both:
        await addForSource(true);
        await addForSource(false);
      case _BrightnessMode.light:
        await addForSource(true);
      case _BrightnessMode.dark:
        await addForSource(false);
    }

    if (!mounted) return;
    final stops = _gradientForMode(_mode);
    setState(() {
      _bgStopIndex = stops.length - 1;
      _hsv = HSVColor.fromColor(stops[_bgStopIndex]);
      _refreshPreviewStyle();
    });
    _syncHexField();
    context.read<ThemeCubit>().refresh();
  }

  Future<void> _removeGradientStop(int index) async {
    await _flushSave();
    final currentStops = _gradientForMode(_mode);
    if (currentStops.length <= 1) return;

    Future<void> removeForSource(bool isLightSource) async {
      final setting = isLightSource
          ? SettingsRegistry.customBackgroundGradientLight
          : SettingsRegistry.customBackgroundGradientDark;
      final stops = List<Color>.from(
        _currentGradient(isLightSource: isLightSource),
      );
      if (stops.length > 1 && index < stops.length) {
        stops.removeAt(index);
        await _settings.set(setting, stops.toHexSettingJson());
        if (index == 0 && stops.isNotEmpty) {
          final colorSetting = isLightSource
              ? SettingsRegistry.customBackgroundColorLight
              : SettingsRegistry.customBackgroundColorDark;
          await _settings.set(colorSetting, stops.first.toHexSetting());
        }
      }
    }

    switch (_mode) {
      case _BrightnessMode.both:
        await removeForSource(true);
        await removeForSource(false);
      case _BrightnessMode.light:
        await removeForSource(true);
      case _BrightnessMode.dark:
        await removeForSource(false);
    }

    if (!mounted) return;
    final stops = _gradientForMode(_mode);
    final newIndex = index.clamp(0, math.max(0, stops.length - 1)).toInt();
    setState(() {
      _bgStopIndex = newIndex;
      _hsv = HSVColor.fromColor(stops[newIndex]);
      _refreshPreviewStyle();
    });
    _syncHexField();
    context.read<ThemeCubit>().refresh();
  }

  Future<void> _reset() async {
    _saveTimer?.cancel();
    _pendingSave = null;
    if (_seedMode) {
      _applySeed(HSVColor.fromColor(_defaults[_ThemeSlot.accent]!.$1));
      return;
    }
    final slot = _slot;
    if (slot == null) return;

    if (slot == _ThemeSlot.background) {
      final lightList = _defaultGradients.light;
      final darkList = _defaultGradients.dark;
      switch (_mode) {
        case _BrightnessMode.both:
          await _settings.set(
            SettingsRegistry.customBackgroundGradientLight,
            lightList.toHexSettingJson(),
          );
          await _settings.set(
            SettingsRegistry.customBackgroundGradientDark,
            darkList.toHexSettingJson(),
          );
          await _settings.set(
            SettingsRegistry.customBackgroundColorLight,
            lightList.first.toHexSetting(),
          );
          await _settings.set(
            SettingsRegistry.customBackgroundColorDark,
            darkList.first.toHexSetting(),
          );
        case _BrightnessMode.light:
          await _settings.set(
            SettingsRegistry.customBackgroundGradientLight,
            lightList.toHexSettingJson(),
          );
          await _settings.set(
            SettingsRegistry.customBackgroundColorLight,
            lightList.first.toHexSetting(),
          );
        case _BrightnessMode.dark:
          await _settings.set(
            SettingsRegistry.customBackgroundGradientDark,
            darkList.toHexSettingJson(),
          );
          await _settings.set(
            SettingsRegistry.customBackgroundColorDark,
            darkList.first.toHexSetting(),
          );
      }

      if (!mounted) return;
      setState(() {
        _bgStopIndex = 0;
        final defStops = switch (_mode) {
          _BrightnessMode.light => lightList,
          _BrightnessMode.dark => darkList,
          _BrightnessMode.both => _originalIsLight ? lightList : darkList,
        };
        _hsv = HSVColor.fromColor(defStops.first);
        _refreshPreviewStyle();
      });
      _syncHexField();
      context.read<ThemeCubit>().refresh();
      return;
    }

    final (lightSetting, darkSetting) = _settingsFor(slot);
    final (lightDefault, darkDefault) = _defaults[slot]!;

    // Each brightness variant is restored to its *own* proper default —
    // in "both" mode this must not collapse light and dark to the same
    // color, since e.g. background's light/dark defaults are intentionally
    // very different.
    switch (_mode) {
      case _BrightnessMode.both:
        await _settings.set(lightSetting, lightDefault.toHexSetting());
        await _settings.set(darkSetting, darkDefault.toHexSetting());
      case _BrightnessMode.light:
        await _settings.set(lightSetting, lightDefault.toHexSetting());
      case _BrightnessMode.dark:
        await _settings.set(darkSetting, darkDefault.toHexSetting());
    }

    if (!mounted) return;
    setState(() {
      _hsv = HSVColor.fromColor(switch (_mode) {
        _BrightnessMode.light => lightDefault,
        _BrightnessMode.dark => darkDefault,
        _BrightnessMode.both =>
          lightDefault == darkDefault
              ? lightDefault
              : (_originalIsLight ? lightDefault : darkDefault),
      });
      _refreshPreviewStyle();
    });
    _syncHexField();
    context.read<ThemeCubit>().refresh();
  }

  void _randomize() => _applyHsv(math.Random().nextVividHSVColor());

  void _onHexSubmit(String value) {
    final cleaned = value.replaceAll("#", "").trim();
    if (cleaned.length == 6) {
      final parsed = int.tryParse("0xFF$cleaned");
      if (parsed == null) return;
      _applyHsv(HSVColor.fromColor(Color(parsed)));
    } else if (cleaned.length == 8) {
      final parsed = int.tryParse("0x$cleaned");
      if (parsed == null) return;
      _applyHsv(HSVColor.fromColor(Color(parsed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _popAndRestore();
      },
      child: BlocProvider<ThemeCubit>.value(
        value: widget.data.themeCubit,
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, _) {
            // a settings write resets appStyle to the app's own theme, so the
            // preview is put back on every build instead of after each write
            _refreshPreviewStyle();
            return Scaffold(
              backgroundColor: Colors.transparent,
              body: Container(
                decoration: BoxDecoration(
                  color: appStyle.colors.backgroundLinearGradient == null
                      ? appStyle.colors.background
                      : null,
                  gradient: appStyle.colors.backgroundLinearGradient,
                ),
                child: SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                        child: _header(context),
                      ),
                      // The controls float over the bottom of the preview
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(child: _previewCarousel()),
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: _bottomEditor(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final l10n = widget.data.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        BackHeader.link(l10n.s_customization, onTap: _popAndRestore),
        Text(
          headingText(l10n.s_c_colors_theme_header),
          style: appStyle.fonts.H_H2.apply(color: appStyle.colors.textPrimary),
        ),
      ],
    );
  }

  Widget _previewCarousel() {
    return CarouselSlider(
      options: CarouselOptions(
        height: double.infinity,
        viewportFraction: 1.0,
        enableInfiniteScroll: false,
        enlargeCenterPage: false,
        padEnds: false,
      ),
      items: buildThemePreviewCarouselItems(
        data: widget.data,
        preview: _preview,
        style: appStyle,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        radius: 32,
      ),
    );
  }

  Widget _bottomEditor() {
    final fadeTo =
        appStyle.colors.backgroundGradient?.last ?? appStyle.colors.background;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 64, 20, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [fadeTo.withAlpha(0), fadeTo],
          stops: const [0, 0.3],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_seedMode) ...[
            Column(
              spacing: 12,
              children: [_hueSlider(), _seedSaturationSlider()],
            ),
            const SizedBox(height: 24),
            _hexRow(),
            const SizedBox(height: 20),
          ],
          if (_slot != null) ...[
            if (_slot == _ThemeSlot.background) ...[
              Center(child: _backgroundGradientBar()),
              const SizedBox(height: 20),
            ],
            Column(
              spacing: 12,
              children: [
                _hueSlider(),
                _saturationSlider(),
                _valueSlider(),
                _opacitySlider(),
              ],
            ),
            const SizedBox(height: 24),
            _hexRow(),
            const SizedBox(height: 20),
          ],
          _slotBar(),
          const SizedBox(height: 22),
          _modeBar(),
        ],
      ),
    );
  }

  /// Every track shows the colors the slider would really give, at the
  /// current values of the other sliders
  Widget _hueSlider() {
    final solid = _hsv.withAlpha(1);
    return ColorSlider(
      value: _hsv.hue / 360,
      trackGradient: LinearGradient(
        colors: [
          for (var h = 0; h <= 360; h += 60)
            solid.withHue(h.toDouble()).toColor(),
        ],
      ),
      thumbColor: solid.toColor(),
      onChanged: (t) => _applyHsv(_hsv.withHue(t * 360)),
    );
  }

  Widget _saturationSlider() {
    final solid = _hsv.withAlpha(1);
    return ColorSlider(
      value: _hsv.saturation,
      trackGradient: LinearGradient(
        colors: [
          solid.withSaturation(0).toColor(),
          solid.withSaturation(1).toColor(),
        ],
      ),
      thumbColor: solid.toColor(),
      onChanged: (t) => _applyHsv(_hsv.withSaturation(t)),
    );
  }

  Widget _seedSaturationSlider() {
    final fullSat = _hsv.withSaturation(1).withValue(1).toColor();
    return ColorSlider(
      value: _hsv.saturation,
      trackGradient: LinearGradient(colors: [Colors.white, fullSat]),
      thumbColor: _hsv.toColor(),
      onChanged: (t) => _applyHsv(_hsv.withSaturation(t)),
    );
  }

  /// Brightness on its own, so moving it leaves the hue and saturation
  /// where they are
  Widget _valueSlider() {
    return ColorSlider(
      value: _hsv.value,
      trackGradient: LinearGradient(
        colors: [Colors.black, _hsv.withValue(1).withAlpha(1).toColor()],
      ),
      thumbColor: _hsv.toColor(),
      onChanged: (t) => _applyHsv(_hsv.withValue(t)),
    );
  }

  /// No more than 60% see-through, see [minThemeAlpha]. Shadows are faint on
  /// purpose and keep the whole range.
  Widget _opacitySlider() {
    final solid = _hsv.toColor().withAlpha(255);
    final floor = _slot == _ThemeSlot.shadow ? 0.0 : minThemeAlpha;
    return ColorSlider(
      value: ((_hsv.alpha - floor) / (1 - floor)).clamp(0.0, 1.0),
      trackGradient: LinearGradient(
        colors: [
          solid.withValues(alpha: floor),
          solid,
        ],
      ),
      thumbColor: _hsv.toColor(),
      onChanged: (t) => _applyHsv(_hsv.withAlpha(floor + t * (1 - floor))),
    );
  }

  Widget _hexRow() {
    return Row(
      children: [
        _iconButton(Majesticon.reloadLine, _reset),
        const Spacer(),
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _hsv.toColor(),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          "HEX",
          style: appStyle.fonts.B_12R.copyWith(
            color: appStyle.colors.textPrimary,
            fontVariations: const [FontVariation("wght", 500)],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 108,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: appStyle.colors.card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Focus(
            onFocusChange: (focused) => setState(() => _hexFocused = focused),
            child: TextField(
              controller: _hexController,
              keyboardType: TextInputType.text,
              textCapitalization: TextCapitalization.characters,
              maxLength: 8,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9a-fA-F]')),
              ],
              onSubmitted: _onHexSubmit,
              style: appStyle.fonts.H_16px.apply(
                color: appStyle.colors.textPrimary,
              ),
              decoration: InputDecoration(
                counterText: "",
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                prefixText: "#",
                prefixStyle: appStyle.fonts.H_16px.apply(
                  color: appStyle.colors.textPrimary,
                ),
                hintText: "FFFFFF",
                hintStyle: appStyle.fonts.H_16px.apply(
                  color: appStyle.colors.textTertiary,
                ),
              ),
            ),
          ),
        ),
        const Spacer(),
        _iconButton(Majesticon.repeatCircleSolid, _randomize),
      ],
    );
  }

  Widget _iconButton(Object icon, VoidCallback onTap) {
    return FirkaIconButton(
      onTap: onTap,
      child: FirkaIconWidget(
        FirkaIconType.majesticons,
        icon,
        size: 20,
        color: appStyle.colors.accent,
      ),
    );
  }

  Widget _slotBar() {
    final l10n = widget.data.l10n;
    final labels = <_ThemeSlot, String>{
      _ThemeSlot.accent: l10n.s_c_slot_accent,
      _ThemeSlot.background: l10n.s_c_slot_background,
      _ThemeSlot.card: l10n.s_c_slot_cards,
      _ThemeSlot.button: l10n.s_c_slot_buttons,
      _ThemeSlot.secondary: l10n.s_c_slot_secondary,
      _ThemeSlot.text: l10n.s_c_slot_text,
      _ThemeSlot.textSecondary: l10n.s_c_slot_text_secondary,
      _ThemeSlot.textTertiary: l10n.s_c_slot_text_tertiary,
      _ThemeSlot.shadow: l10n.s_c_slot_shadow,
      _ThemeSlot.success: l10n.s_c_slot_success,
      _ThemeSlot.warningAccent: l10n.s_c_slot_warning,
      _ThemeSlot.warningText: l10n.s_c_slot_warning_text,
      _ThemeSlot.warningCard: l10n.s_c_slot_warning_card,
      _ThemeSlot.errorAccent: l10n.s_c_slot_error,
      _ThemeSlot.errorText: l10n.s_c_slot_error_text,
      _ThemeSlot.errorCard: l10n.s_c_slot_error_card,
    };

    // The picked pill is scrolled to the middle of the strip
    final selected = _seedMode ? "seed" : _slot;
    if (selected != _scrolledTo) {
      _scrolledTo = selected;
      final selectedKey = _pillKeys[selected];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = selectedKey?.currentContext;
        if (ctx == null) return;
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      });
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          _pill(
            l10n.s_c_theme_header,
            key: _pillKeys.putIfAbsent("seed", GlobalKey.new),
            selected: _seedMode,
            onTap: _selectSeed,
          ),
          Container(width: 1, height: 8, color: appStyle.colors.a15p),
          if (!_customOpen)
            _pill(l10n.s_c_custom_colors, selected: false, onTap: _openCustom)
          else
            for (final slot in _ThemeSlot.values)
              if (!_alertSlots.contains(slot))
                _pill(
                  labels[slot]!,
                  key: _pillKeys.putIfAbsent(slot, GlobalKey.new),
                  selected: slot == _slot,
                  onTap: () => _selectSlot(slot),
                ),
        ],
      ),
    );
  }

  Widget _modeBar() {
    final l10n = widget.data.l10n;
    final labels = <_BrightnessMode, String>{
      _BrightnessMode.both: l10n.s_c_mode_both,
      _BrightnessMode.light: l10n.s_c_theme_light,
      _BrightnessMode.dark: l10n.s_c_theme_dark,
    };

    return FirkaCard.single(
      height: 52,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(6),
      child: Row(
        children: [
          for (final mode in _BrightnessMode.values) ...[
            if (mode != _BrightnessMode.both)
              Container(
                width: 1,
                height: 12,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                color: appStyle.colors.a15p,
              ),
            Expanded(
              child: _segment(
                labels[mode]!,
                selected: mode == _mode,
                onTap: () => _selectMode(mode),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _backgroundGradientBar() {
    final stops = _gradientForMode(_mode);
    final l10n = widget.data.l10n;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < stops.length; i++) ...[
            _pill(
              "${l10n.s_c_slot_background} ${i + 1}",
              selected: i == _bgStopIndex,
              onTap: () async {
                await _flushSave();
                if (!mounted) return;
                final saved = _gradientForMode(_mode);
                setState(() {
                  _bgStopIndex = i;
                  _hsv = HSVColor.fromColor(saved[i]);
                  _refreshPreviewStyle();
                });
                _syncHexField();
              },
            ),
            const SizedBox(width: 8),
          ],
          _gradientActionButton(
            icon: Majesticon.plusLine,
            onTap: _addGradientStop,
          ),
          if (stops.length > 1) ...[
            const SizedBox(width: 8),
            _gradientActionButton(
              icon: Majesticon.minusLine,
              onTap: () => _removeGradientStop(_bgStopIndex),
            ),
          ],
        ],
      ),
    );
  }

  Widget _gradientActionButton({
    required Object icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        width: 34,
        decoration: BoxDecoration(
          color: appStyle.colors.buttonSecondaryFill,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: FirkaIconWidget(
            FirkaIconType.majesticons,
            icon,
            size: 20,
            color: appStyle.colors.accent,
          ),
        ),
      ),
    );
  }

  Widget _pill(
    String label, {
    Key? key,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? appStyle.colors.accent
              : appStyle.colors.buttonSecondaryFill,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          style: selected
              ? appStyle.fonts.B_14SB.apply(
                  color: appStyle.colors.textPrimaryLight,
                )
              : appStyle.fonts.B_14R.apply(
                  color: appStyle.colors.textPrimary.withAlpha(204),
                ),
        ),
      ),
    );
  }

  Widget _segment(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        height: 40,
        decoration: BoxDecoration(
          color: selected
              ? appStyle.colors.buttonSecondaryFill
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
        ),
      ),
    );
  }
}
