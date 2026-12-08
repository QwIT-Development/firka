import "package:carousel_slider/carousel_slider.dart";
import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:majesticons_flutter/majesticons_flutter.dart";

import "package:firka/app/app_state.dart";
import "package:firka/app/initialization.dart";
import "package:firka_common/core/bloc/theme_cubit.dart";
import "package:firka_common/ui/components/firka_icon_button.dart";
import "package:firka/ui/phone/screens/themes/preview/theme_preview_data.dart";
import "package:firka/ui/phone/screens/themes/preview/theme_preview_pages.dart";
import "package:firka/core/theme_palette.dart";
import "package:firka/core/theme_sync.dart";
import "package:firka/ui/phone/screens/themes/sheets/theme_sheets.dart";
import "package:firka/ui/phone/screens/themes/user_theme.dart";
import "package:firka/ui/phone/screens/themes/widgets/theme_name_label.dart";
import "package:firka/ui/phone/screens/themes/widgets/theme_swatch_icon.dart";
import "package:firka_common/ui/shared/back_header.dart";
import "package:firka_common/ui/shared/firka_icon.dart";
import "package:firka_common/ui/theme/style.dart";
import "package:firka_common/ui/components/firka_card.dart";

class ThemeScreen extends StatefulWidget {
  final AppInitialization data;
  final ThemeScreenArgs args;

  const ThemeScreen(this.data, this.args, {super.key});

  @override
  State<ThemeScreen> createState() => _ThemeScreenState();
}

class _ThemeScreenState extends State<ThemeScreen> {
  late final ThemePreviewData _preview;

  /// The carousel renders with this instead of the global style, so looking at
  /// a theme never recolors the rest of the app.
  late FirkaStyle _previewStyle;

  UserTheme get _theme => widget.args.theme;

  @override
  void initState() {
    super.initState();
    _preview = ThemePreviewData.build();
    _previewStyle = _buildPreviewStyle();
  }

  FirkaStyle _buildPreviewStyle() {
    final overrides = _previewOverrides();
    return buildStyleForBrightness(
      appStyle.isLight,
      isCustomTheme: !_theme.isBuiltin,
      // The overrides already are this theme's colors, so they apply even
      // when it is a builtin, which otherwise skips the custom slots
      forceCustomColors: overrides != null,
      colorOverrides: overrides,
    );
  }

  Map<int, String>? _previewOverrides() {
    // shareCode, not code: builtins keep no stored code, theirs is computed
    final code = _theme.shareCode;
    if (code.isEmpty) return null;
    try {
      return themeCodeOverrides(code);
    } on FormatException {
      return null;
    }
  }

  String get _originLabel {
    final l10n = widget.data.l10n;
    switch (_theme.origin) {
      case ThemeOrigin.builtin:
        return l10n.s_c_themes_builtin_label;
      case ThemeOrigin.own:
        return l10n.s_c_themes_own_label;
      case ThemeOrigin.downloaded:
        return l10n.s_c_themes_imported_label;
    }
  }

  Future<void> _delete() async {
    final confirmed = await showThemeDeleteSheet(context, widget.data.l10n);
    if (!confirmed || !mounted) return;
    await widget.args.onDelete(_theme.id);
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;

    return BlocBuilder<ThemeCubit, ThemeState>(
      bloc: widget.data.themeCubit,
      builder: (context, _) {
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
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BackHeader.link(l10n.s_c_theme_header),
                    const SizedBox(height: 13),
                    Row(
                      children: [
                        ThemeSwatchIcon(swatch: _theme.swatch, size: 26),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ThemeNameLabel(
                                name: _theme.name,
                                editable: _theme.canRename,
                                style: appStyle.fonts.H_18px.apply(
                                  color: appStyle.colors.textPrimary,
                                ),
                                onChanged: (value) {
                                  setState(() => _theme.name = value);
                                  widget.args.onChanged();
                                },
                              ),
                              Text(
                                _originLabel,
                                style: appStyle.fonts.B_14R.apply(
                                  color: appStyle.colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          spacing: 8,
                          children: [
                            if (_theme.canEdit)
                              FirkaIconButton(
                                onTap: () async {
                                  // apply this theme before editing so the
                                  // editor sees the right colors
                                  await widget.args.onUse(_theme.id);
                                  if (!mounted) return;
                                  await context.push("/theme-editor");
                                  if (!mounted) return;
                                  setState(() {
                                    _theme.swatch =
                                        UserTheme.swatchFromAppStyle();
                                    _theme.code = captureThemeCode(
                                      widget.data.settings,
                                    );
                                    appStyle = buildStyleForBrightness(
                                      appStyle.isLight,
                                      isCustomTheme: true,
                                    );
                                    // _theme.code just changed, so rebuild the
                                    // preview from the edited colors
                                    _previewStyle = _buildPreviewStyle();
                                  });
                                  widget.args.onChanged();
                                },
                                child: FirkaIconWidget(
                                  FirkaIconType.majesticons,
                                  Majesticon.editPen2Solid,
                                  size: 20,
                                  color: appStyle.colors.textPrimary,
                                ),
                              ),
                            if (_theme.canShare)
                              FirkaIconButton(
                                onTap: () => showThemeShareSheet(
                                  context,
                                  theme: _theme,
                                  data: widget.data,
                                  onPublish: () async {
                                    _theme.shareId = await publishTheme(
                                      widget.data.settings,
                                      _theme,
                                    );
                                    widget.args.onChanged();
                                    if (mounted) setState(() {});
                                  },
                                ),
                                child: FirkaIconWidget(
                                  FirkaIconType.majesticons,
                                  Majesticon.shareSolid,
                                  size: 20,
                                  color: appStyle.colors.textPrimary,
                                ),
                              ),
                            if (_theme.canDelete)
                              FirkaIconButton(
                                onTap: _delete,
                                color: appStyle.colors.accent,
                                child: FirkaIconWidget(
                                  FirkaIconType.majesticons,
                                  Majesticon.deleteBinSolid,
                                  size: 20,
                                  color: appStyle.colors.textPrimary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: CarouselSlider(
                        options: CarouselOptions(
                          height: double.infinity,
                          // 258 wide cards plus the 8 between them, on 335
                          viewportFraction: (258 + 8) / 335,
                          enableInfiniteScroll: false,
                          enlargeCenterPage: false,
                          padEnds: false,
                        ),
                        items: buildThemePreviewCarouselItems(
                          data: widget.data,
                          preview: _preview,
                          style: _previewStyle,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: () async {
                        await widget.args.onUse(_theme.id);
                        if (!context.mounted) return;
                        context.pop();
                      },
                      child: FirkaCard(
                        height: 48,
                        rounding: 12,
                        margin: EdgeInsets.zero,
                        padding: EdgeInsets.zero,
                        color: appStyle.colors.accent,
                        left: const [],
                        center: [
                          Text(
                            l10n.s_c_themes_use,
                            style: appStyle.fonts.H_18px.apply(
                              color: appStyle.colors.textPrimaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
