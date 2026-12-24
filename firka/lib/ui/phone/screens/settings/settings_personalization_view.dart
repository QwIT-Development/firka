import "package:firka_common/ui/components/tab_chips.dart";
import "package:firka/ui/phone/screens/subjects/subjects_screen.dart";
import "package:firka/app/app_state.dart";
import "package:firka/core/bloc/theme_cubit.dart";
import "package:firka/core/settings/settings_repository.dart";
import "package:firka/core/settings/settings_schema.dart";
import "package:firka/core/settings/settings_ui.dart";
import "package:firka/core/settings/title_font.dart";
import "package:firka/l10n/app_localizations.dart";
import "package:firka/core/theme_palette.dart";
import "package:firka/ui/phone/screens/settings/settings_metrics.dart";
import "package:firka/ui/phone/screens/settings/settings_toggle.dart";
import "package:firka/ui/phone/screens/themes/builtin_theme_id.dart";
import "package:firka/ui/phone/screens/themes/user_theme.dart";
import "package:firka_common/ui/shared/back_header.dart";
import "package:firka/ui/shared/firka_icon.dart";
import "package:firka/ui/theme/style.dart";
import "package:firka_common/ui/components/firka_card.dart";
import "package:firka_common/ui/theme/core_theme.dart";
import "package:firka_common/ui/theme/grade_theme.dart";
import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:majesticons_flutter/majesticons_flutter.dart";

class SettingsPersonalizationView extends StatefulWidget {
  final AppInitialization data;
  final SettingsUiPersonalization item;

  const SettingsPersonalizationView({
    required this.data,
    required this.item,
    super.key,
  });

  @override
  State<SettingsPersonalizationView> createState() =>
      _SettingsPersonalizationViewState();
}

class _SettingsPersonalizationViewState
    extends State<SettingsPersonalizationView> {
  bool _fontPickerExpanded = false;

  SettingsRepository get _settings => widget.data.settings;
  AppLocalizations get _l10n => widget.data.l10n;

  Color get _selectedSurface => appStyle.colors.buttonSecondaryFill;

  @override
  void initState() {
    super.initState();
    regenerateM3eTheme().then((_) {
      if (mounted) setState(() {});
    });
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
    );
  }

  /// A labelled block: the label, then its rows 10 apart
  Widget _section(String label, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: settingsItemGap,
      children: [_sectionLabel(label), ...children],
    );
  }

  Widget _row({
    required List<Widget> left,
    List<Widget> right = const [],
    Color? color,
    double height = settingsItemHeight,
  }) {
    return FirkaCard(
      height: height,
      margin: EdgeInsets.zero,
      padding: settingsItemPadding,
      color: color,
      left: left,
      right: right,
    );
  }

  Widget _shortcutRow({
    required String title,
    FirkaIconType? iconType,
    Object? iconData,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: _row(
        left: [
          if (iconType != null && iconData != null) ...[
            FirkaIconWidget(iconType, iconData, color: appStyle.colors.accent),
            const SizedBox(width: 12),
          ],
          Text(
            title,
            style: appStyle.fonts.B_16SB.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  /// Which part of the page shows: appearance, subjects or fonts
  var _tab = 0;

  Widget _syncThemeRow() {
    final value = _settings.get(SettingsRegistry.syncAccountTheme);
    return _row(
      left: [
        Text(
          _l10n.s_ag_sync_theme,
          style: appStyle.fonts.B_16SB.apply(
            color: appStyle.colors.textPrimary,
          ),
        ),
      ],
      right: [
        SettingsToggle(
          value: value,
          scale: settingsScale(context),
          onChanged: (v) async {
            await _settings.set(SettingsRegistry.syncAccountTheme, v);
            setState(() {});
          },
        ),
      ],
    );
  }

  List<Color> _coreSwatch(CoreThemeColors colors) {
    return [colors.secondary, colors.accent, colors.background, colors.card];
  }

  List<Color> _gradeSwatch(GradeThemeColors colors) {
    return [
      colors.grade5,
      colors.grade4,
      colors.grade3,
      colors.grade2,
      colors.grade1,
    ];
  }

  Widget _coreThemePager() {
    final isCustomTheme = !isBuiltinThemeId(
      _settings.get(SettingsRegistry.selectedThemeId),
    );

    if (isCustomTheme) {
      return IgnorePointer(
        child: _PresetSwatchPager(
          key: const ValueKey("core-themes-custom"),
          height: 145,
          swatches: [
            [
              appStyle.colors.secondary,
              appStyle.colors.accent,
              appStyle.colors.background,
              appStyle.colors.card,
            ],
          ],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
      );
    }

    final cores = coreThemes.values.toList(growable: false);
    final selectedId = _settings.get(SettingsRegistry.selectedCoreThemeId);
    var selectedIndex = cores.indexWhere((theme) => theme.id == selectedId);
    if (selectedIndex < 0) selectedIndex = 0;

    return _PresetSwatchPager(
      key: const ValueKey("core-themes"),
      height: 145,
      swatches: [
        for (final core in cores)
          _coreSwatch(core.forBrightness(appStyle.isLight)),
      ],
      selectedIndex: selectedIndex,
      onSelected: (index) async {
        await _settings.set(
          SettingsRegistry.selectedCoreThemeId,
          cores[index].id,
        );
      },
    );
  }

  Widget _gradeThemePager() {
    final grades = gradeThemes.values.toList(growable: false);
    final isCustomTheme = !isBuiltinThemeId(
      _settings.get(SettingsRegistry.selectedThemeId),
    );
    final selectedId = _settings.get(SettingsRegistry.selectedGradeThemeId);
    var presetIndex = grades.indexWhere((theme) => theme.id == selectedId);
    if (presetIndex < 0) presetIndex = 0;

    // A custom theme keeps its own grade colors, they are the first page
    final c = appStyle.colors;
    final own = [c.grade5, c.grade4, c.grade3, c.grade2, c.grade1];
    final offset = isCustomTheme ? 1 : 0;
    final usesPreset =
        _gradeSwatch(
          grades[presetIndex].forBrightness(appStyle.isLight),
        ).toString() ==
        own.toString();

    return _PresetSwatchPager(
      key: ValueKey("grade-themes-$isCustomTheme"),
      height: 80,
      swatches: [
        if (isCustomTheme) own,
        for (final grade in grades)
          _gradeSwatch(grade.forBrightness(appStyle.isLight)),
      ],
      selectedIndex: isCustomTheme && !usesPreset ? 0 : presetIndex + offset,
      editedIndex: isCustomTheme ? 0 : null,
      onSelected: (index) async {
        if (index < offset) return;
        final grade = grades[index - offset];
        await _settings.set(SettingsRegistry.selectedGradeThemeId, grade.id);
        // A custom theme draws its own grade colors, so copy the preset in
        if (isCustomTheme) {
          await applyGradeColors(
            _settings,
            grade.forBrightness(appStyle.isLight),
          );
        }
      },
    );
  }

  /// Opens an editor on the colors on screen right now. A built-in theme
  /// keeps its colors in the presets, so they are copied into the custom
  /// settings first, the editors only read those
  Future<void> _customize(String route) async {
    final selectedId = _settings.get(SettingsRegistry.selectedThemeId);
    if (isBuiltinThemeId(selectedId)) {
      final builtin = UserTheme.builtin(
        _l10n.s_c_themes_builtin_name,
        coreId: _settings.get(SettingsRegistry.selectedCoreThemeId),
        gradeId: _settings.get(SettingsRegistry.selectedGradeThemeId),
      );
      await applyThemeCode(_settings, builtin.shareCode);
      final grade = resolveGrade(
        _settings.get(SettingsRegistry.selectedGradeThemeId),
      );
      await applyGradeColors(_settings, grade.forBrightness(appStyle.isLight));
    }
    if (!mounted) return;
    await context.push(route);
  }

  Widget _customizeButton({required String route}) {
    return GestureDetector(
      onTap: () => _customize(route),
      child: _row(
        left: [
          Text(
            _l10n.s_c_customize,
            style: appStyle.fonts.B_16SB.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _checkMark({double size = 20}) {
    // The design marks the selection with a bare check glyph, not a
    // Material checkbox (Figma majesticons:check)
    return FirkaIconWidget(
      FirkaIconType.majesticonsLocal,
      "check",
      size: size,
      color: appStyle.colors.secondary,
    );
  }

  /// The picked option is a full card in semibold with a check, the others
  /// are dimmed to half
  Widget _option({
    required Widget label,
    required bool selected,
    required VoidCallback onTap,
    double checkSize = 20,
  }) {
    final card = _row(
      color: selected ? null : appStyle.colors.card.withAlpha(128),
      left: [label],
      right: [if (selected) _checkMark(size: checkSize)],
    );
    if (selected) return card;
    return GestureDetector(onTap: onTap, child: card);
  }

  Widget _themeOption(String label, ThemeBrightness value) {
    final selected = _settings.get(SettingsRegistry.themeBrightness) == value;

    return _option(
      selected: selected,
      label: Text(
        label,
        style: (selected ? appStyle.fonts.B_16SB : appStyle.fonts.B_16R).apply(
          color: appStyle.colors.textPrimary,
        ),
      ),
      onTap: () async {
        await _settings.set(SettingsRegistry.themeBrightness, value);
        setState(() {});
      },
    );
  }

  Widget _fontCard(TitleFont font, {required bool selected}) {
    final style = TextStyle(
      fontFamily: font.fontFamily,
      fontSize: 24,
      fontVariations: font.supportsWeight
          ? [FontVariation("wght", _settings.get(SettingsRegistry.titleWeight))]
          : null,
      color: appStyle.colors.textPrimary,
    );

    return _option(
      selected: selected,
      checkSize: 16,
      label: Text(font.displayName, style: style),
      onTap: () async {
        await _settings.set(SettingsRegistry.titleFont, font);
        setState(() {});
      },
    );
  }

  Widget _changeRow() {
    return GestureDetector(
      onTap: () {
        setState(() => _fontPickerExpanded = !_fontPickerExpanded);
      },
      child: _row(
        height: 52,
        left: [
          Text(
            _l10n.s_c_change,
            style: appStyle.fonts.B_16SB.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
        ],
        right: [
          AnimatedRotation(
            turns: _fontPickerExpanded ? 0.5 : 0,
            duration: _expandDuration,
            curve: Curves.easeOutCubic,
            child: FirkaIconWidget(
              FirkaIconType.majesticons,
              Majesticon.chevronDownLine,
              size: 20,
              color: appStyle.colors.accent,
            ),
          ),
        ],
      ),
    );
  }

  static const _expandDuration = Duration(milliseconds: 280);

  /// Every font stays in the tree so opening and closing the list can grow
  /// and shrink the ones that are not picked instead of jumping
  Widget _fontPicker(TitleFont selected) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final font in TitleFont.values)
          _collapsible(
            visible: _fontPickerExpanded || font == selected,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _fontCard(font, selected: font == selected),
            ),
          ),
        _changeRow(),
      ],
    );
  }

  Widget _collapsible({required bool visible, required Widget child}) {
    return ClipRect(
      child: AnimatedAlign(
        alignment: Alignment.topCenter,
        heightFactor: visible ? 1 : 0,
        duration: _expandDuration,
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: _expandDuration,
          curve: Curves.easeOutCubic,
          child: child,
        ),
      ),
    );
  }

  double _textWidth(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  Widget _weightDot() {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: appStyle.colors.a15p,
      ),
    );
  }

  Widget _weightThumb({required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: appStyle.colors.accent,
      ),
    );
  }

  Widget _weightSlider() {
    final setting = SettingsRegistry.titleWeight;
    final value = _settings.get(setting);
    const trackHeight = 40.0;
    const thumbSize = 28.0;
    const thumbRadius = thumbSize / 2;
    const edgePad = 14.0;
    const gap = 8.0;
    const endDotSize = 12.0;

    final labelStyle = appStyle.fonts.B_12R.copyWith(
      color: appStyle.colors.textTertiary,
      fontVariations: const [FontVariation("wght", 500)],
    );
    final thinLabel = _l10n.s_c_title_weight_thin;
    final thickLabel = _l10n.s_c_title_weight_thick;
    final thinWidth = _textWidth(thinLabel, labelStyle);
    final thickWidth = _textWidth(thickLabel, labelStyle);

    Future<void> setFromLocalX(double localX, double width) async {
      final start = edgePad + thumbRadius;
      final end = width - edgePad - thumbRadius;
      if (end <= start) return;

      final t = ((localX - start) / (end - start)).clamp(0.0, 1.0);
      final raw = setting.min + t * (setting.max - setting.min);
      final stepped = (raw / setting.step!).round() * setting.step!;
      final clamped = stepped.clamp(setting.min, setting.max).toDouble();
      if (clamped == value) return;

      await _settings.set(setting, clamped);
      setState(() {});
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: settingsItemGap,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            _sectionLabel(_l10n.s_c_title_weight_header),
            Text(
              _l10n.s_c_title_weight_subtitle,
              style: appStyle.fonts.B_16R.apply(
                color: appStyle.colors.textSecondary,
              ),
            ),
          ],
        ),
        FirkaCard.single(
          width: double.infinity,
          height: trackHeight,
          margin: EdgeInsets.zero,
          rounding: trackHeight / 2,
          padding: EdgeInsets.zero,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final start = edgePad + thumbRadius;
              final end = width - edgePad - thumbRadius;
              final t = ((value - setting.min) / (setting.max - setting.min))
                  .clamp(0.0, 1.0);
              final thumbCenterX = start + t * (end - start);
              final thumbLeft = thumbCenterX - thumbRadius;
              final thumbRight = thumbCenterX + thumbRadius;

              final thinLeft = edgePad + endDotSize + gap;
              final thinRight = thinLeft + thinWidth;
              final thickRight = width - edgePad - endDotSize - gap;
              final thickLeft = thickRight - thickWidth;

              final showThin = thumbRight < thinLeft || thumbLeft > thinRight;
              final showThick =
                  thumbRight < thickLeft || thumbLeft > thickRight;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  setFromLocalX(details.localPosition.dx, width);
                },
                onHorizontalDragUpdate: (details) {
                  setFromLocalX(details.localPosition.dx, width);
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: edgePad),
                      child: Row(
                        children: [
                          _weightDot(),
                          const SizedBox(width: gap),
                          Opacity(
                            opacity: showThin ? 1 : 0,
                            child: Text(thinLabel, style: labelStyle),
                          ),
                          const Spacer(),
                          Opacity(
                            opacity: showThick ? 1 : 0,
                            child: Text(thickLabel, style: labelStyle),
                          ),
                          const SizedBox(width: gap),
                          _weightDot(),
                        ],
                      ),
                    ),
                    // The middle step
                    _weightDot(),
                    Positioned(
                      left: thumbLeft,
                      child: _weightThumb(size: thumbSize),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _capitalizationControl() {
    final selected = _settings.get(SettingsRegistry.titleCapitalization);
    final options = [
      (TitleCapitalization.lower, _l10n.s_c_capitalization_lower),
      (TitleCapitalization.normal, _l10n.s_c_capitalization_normal),
      (TitleCapitalization.upper, _l10n.s_c_capitalization_upper),
    ];

    Widget divider() => Container(
      width: 1,
      height: 12,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      color: appStyle.colors.a15p,
    );

    return _section(_l10n.s_c_capitalization_header, [
      FirkaCard.single(
        width: double.infinity,
        height: 52,
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) divider(),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    await _settings.set(
                      SettingsRegistry.titleCapitalization,
                      options[i].$1,
                    );
                    setState(() {});
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected == options[i].$1
                          ? _selectedSurface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      options[i].$2,
                      textAlign: TextAlign.center,
                      style: appStyle.fonts.B_16R.apply(
                        color: appStyle.colors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ThemeCubit>.value(
      value: widget.data.themeCubit,
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, _) {
          final selectedFont = _settings.get(SettingsRegistry.titleFont);
          // subjects and theme sync belong to an account
          final hasUser = widget.data.client != null;
          final tabs = [0, if (hasUser) 1, 2];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              BackHeader(_l10n.s_customization),
              TabChips(
                labels: [
                  for (final tab in tabs)
                    [
                      _l10n.s_c_tab_appearance,
                      _l10n.s_c_tab_subjects,
                      _l10n.s_c_tab_fonts,
                    ][tab],
                ],
                selected: tabs.indexOf(_tab),
                onSelected: (i) => setState(() => _tab = tabs[i]),
              ),
              TabPage(
                index: _tab,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 20,
                  children: [
                    if (_tab == 0) ...[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: settingsItemGap,
                        children: [
                          _shortcutRow(
                            title: _l10n.s_c_my_themes,
                            iconType: FirkaIconType.majesticons,
                            iconData: Majesticon.editPen4Solid,
                            onTap: () => context.push("/themes"),
                          ),
                          if (hasUser) _syncThemeRow(),
                          _shortcutRow(
                            title: _l10n.s_c_change_app_icon,
                            onTap: () {
                              context.push(
                                "/settings",
                                extra: [...widget.item.appIconPickerChildren],
                              );
                            },
                          ),
                        ],
                      ),
                      _section(_l10n.s_c_colors_header, [
                        _coreThemePager(),
                        _customizeButton(route: "/theme-editor"),
                      ]),
                      _section(_l10n.s_c_theme_header, [
                        _themeOption(
                          _l10n.s_c_theme_auto,
                          ThemeBrightness.auto,
                        ),
                        _themeOption(
                          _l10n.s_c_theme_light,
                          ThemeBrightness.light,
                        ),
                        _themeOption(
                          _l10n.s_c_theme_dark,
                          ThemeBrightness.dark,
                        ),
                      ]),
                      _section(_l10n.s_c_grade_colors_header, [
                        _gradeThemePager(),
                        _customizeButton(route: "/grade-colors"),
                      ]),
                    ] else if (_tab == 1)
                      SubjectList(widget.data)
                    else ...[
                      _section(_l10n.s_c_title_style_header, [
                        _fontPicker(selectedFont),
                      ]),
                      _weightSlider(),
                      _capitalizationControl(),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PresetSwatchPager extends StatefulWidget {
  final double height;
  final List<List<Color>> swatches;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// The page of the theme's own colors, marked with a pencil in the dots
  final int? editedIndex;

  const _PresetSwatchPager({
    super.key,
    required this.height,
    required this.swatches,
    required this.selectedIndex,
    required this.onSelected,
    this.editedIndex,
  });

  @override
  State<_PresetSwatchPager> createState() => _PresetSwatchPagerState();
}

class _PresetSwatchPagerState extends State<_PresetSwatchPager> {
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.selectedIndex);
  }

  @override
  void didUpdateWidget(_PresetSwatchPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_controller.hasClients) return;
    if (widget.selectedIndex == oldWidget.selectedIndex) return;
    if (_controller.page?.round() == widget.selectedIndex) return;
    _controller.animateToPage(
      widget.selectedIndex,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _accentFor(double page) {
    final index = page.round().clamp(0, widget.swatches.length - 1);
    final swatch = widget.swatches[index];
    if (swatch.length > 1) return swatch[1];
    return appStyle.colors.accent;
  }

  @override
  Widget build(BuildContext context) {
    return FirkaCard.single(
      width: double.infinity,
      height: widget.height,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: widget.swatches.length,
              physics: widget.swatches.length <= 1
                  ? const NeverScrollableScrollPhysics()
                  : null,
              onPageChanged: (index) {
                if (index == widget.selectedIndex) return;
                widget.onSelected(index);
              },
              itemBuilder: (context, index) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final color in widget.swatches[index])
                      Expanded(child: ColoredBox(color: color)),
                  ],
                );
              },
            ),
            if (widget.swatches.length > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 8,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final page = _controller.hasClients
                          ? (_controller.page ??
                                widget.selectedIndex.toDouble())
                          : widget.selectedIndex.toDouble();
                      return Center(
                        child: _SwatchPageDots(
                          count: widget.swatches.length,
                          page: page,
                          editedIndex: widget.editedIndex,
                          accent: _accentFor(page),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SwatchPageDots extends StatelessWidget {
  final int count;
  final double page;
  final Color accent;
  final int? editedIndex;

  const _SwatchPageDots({
    required this.count,
    required this.page,
    required this.accent,
    this.editedIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: appStyle.colors.buttonSecondaryFill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [for (var i = 0; i < count; i++) _dot(i)],
      ),
    );
  }

  Widget _dot(int index) {
    final t = (1 - (index - page).abs()).clamp(0.0, 1.0);
    if (index == editedIndex) {
      return FirkaIconWidget(
        FirkaIconType.majesticons,
        Majesticon.editPen2Solid,
        size: 10,
        color: Color.lerp(accent.withAlpha(120), accent, t)!,
      );
    }
    final size = 6.0 + 2.0 * t;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.lerp(accent.withAlpha(38), accent, t),
      ),
    );
  }
}
