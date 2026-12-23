import "package:firka/ui/shared/dave_mascot.dart";
import 'package:firka_common/data/isar_writes.dart';
import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:isar_community/isar.dart";
import "package:majesticons_flutter/majesticons_flutter.dart";

import "package:firka/app/app_state.dart";
import "package:firka/core/settings/settings_repository.dart";
import "package:firka/core/settings/settings_schema.dart";
import "package:firka/core/snowflake.dart";
import "package:firka_common/ui/components/firka_icon_button.dart";
import "package:firka/core/theme_palette.dart";
import "package:firka/core/theme_sync.dart";
import "package:firka/ui/phone/screens/themes/builtin_theme_id.dart";
import "package:firka/ui/phone/screens/themes/sheets/theme_sheets.dart";
import "package:firka/ui/phone/screens/themes/user_theme.dart";
import "package:firka/ui/phone/screens/themes/widgets/theme_name_label.dart";
import "package:firka/ui/phone/screens/themes/widgets/theme_swatch_icon.dart";
import "package:firka_common/ui/shared/back_header.dart";
import "package:firka/ui/shared/firka_icon.dart";
import "package:firka/ui/theme/style.dart";
import "package:firka_common/data/database.dart";
import "package:firka_common/data/models/user_theme_model.dart";
import "package:firka_common/ui/components/firka_card.dart";

class ThemesScreen extends StatefulWidget {
  final AppInitialization data;

  /// Opens the import sheet on start, with this share link already read in
  /// when it is not empty
  final String? importLink;

  const ThemesScreen(this.data, {this.importLink, super.key});

  @override
  State<ThemesScreen> createState() => _ThemesScreenState();
}

class _ThemesScreenState extends State<ThemesScreen> {
  late List<UserTheme> _storedThemes;
  late String _selectedId;
  bool _loading = true;

  UserTheme get _builtin => UserTheme.builtin(
    widget.data.l10n.s_c_themes_builtin_name,
    coreId: Settings.selectedCoreThemeId.value,
    gradeId: Settings.selectedGradeThemeId.value,
    isLight: appStyle.isLight,
  );

  @override
  void initState() {
    super.initState();
    _storedThemes = [];
    _selectedId = normalizeSelectedThemeId(Settings.selectedThemeId.value);
    _loadThemes();
    final importLink = widget.importLink;
    if (importLink != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _importTheme(importLink);
      });
    }
  }

  Future<void> _loadThemes() async {
    // pull this account's own theme, and catch up on any edits the owners of
    // the imported ones have made since
    await syncThemeFromServer(widget.data.settings);
    await refreshSharedThemes(widget.data.settings);
    if (!mounted) return;

    final stored = await isarInit.userThemeModels.where().findAll();
    if (!mounted) return;

    final normalized = normalizeSelectedThemeId(Settings.selectedThemeId.value);
    if (normalized != Settings.selectedThemeId.value) {
      await Settings.selectedThemeId.set(normalized);
    }

    setState(() {
      _storedThemes = stored.map(UserTheme.fromModel).toList();
      _selectedId = normalized;
      final knownIds = {_builtin.id, ..._storedThemes.map((t) => t.id)};
      if (isBuiltinThemeId(_selectedId)) {
        // Always use the composed builtin id for the current core/grade.
        _selectedId = _builtin.id;
      } else if (!knownIds.contains(_selectedId)) {
        _selectedId = _builtin.id;
      }
      _loading = false;
    });

    if (isBuiltinThemeId(_selectedId) &&
        Settings.selectedThemeId.value != _builtin.id) {
      await Settings.selectedThemeId.set(_builtin.id);
    }
  }

  UserTheme get _selected {
    if (isBuiltinThemeId(_selectedId)) {
      return _builtin;
    }
    return _storedThemes.firstWhere(
      (t) => t.id == _selectedId,
      orElse: () => _builtin,
    );
  }

  List<UserTheme> get _ownThemes =>
      _storedThemes.where((t) => t.isOwn).toList(growable: false);

  List<UserTheme> get _downloadedThemes =>
      _storedThemes.where((t) => t.isDownloaded).toList(growable: false);

  Future<void> _persistTheme(UserTheme theme) async {
    if (theme.isBuiltin) return;
    await isarWrite(
      () => isarInit.writeTxn(
        () => isarInit.userThemeModels.putByThemeId(theme.toModel()),
      ),
    );
  }

  Future<void> _deleteTheme(String id) async {
    await isarWrite(
      () =>
          isarInit.writeTxn(() => isarInit.userThemeModels.deleteByThemeId(id)),
    );
  }

  Future<void> _setSelected(String id) async {
    final next = isBuiltinThemeId(id) ? _builtin.id : id;
    if (isBuiltinThemeId(next)) {
      final (coreId, gradeId) = parseBuiltinThemeId(next);
      await Settings.selectedCoreThemeId.set(coreId);
      await Settings.selectedGradeThemeId.set(gradeId);
    } else {
      // select it first, the colors written next are then saved to this theme
      await Settings.selectedThemeId.setSilently(next);
      final code = _storedThemes.where((t) => t.id == next).firstOrNull?.code;
      if (code != null && code.isNotEmpty) {
        await applyThemeCode(widget.data.settings, code);
      }
    }
    setState(() => _selectedId = next);
    await Settings.selectedThemeId.set(next);
  }

  Future<void> _selectBuiltin() async {
    final id = composeBuiltinThemeId(
      Settings.selectedCoreThemeId.value,
      Settings.selectedGradeThemeId.value,
    );
    await _setSelected(id);
  }

  Future<void> _createTheme() async {
    final name = await showThemeNameSheet(context, widget.data.l10n);
    if (name == null || !mounted) return;

    final theme = UserTheme(
      id: Snowflake.nextId(),
      name: name,
      origin: ThemeOrigin.own,
      swatch: UserTheme.swatchFromAppStyle(),
      code: captureThemeCode(widget.data.settings),
    );
    await _persistTheme(theme);
    if (!mounted) return;
    setState(() => _storedThemes.add(theme));
    await _openTheme(theme);
  }

  Future<void> _importTheme([String link = '']) async {
    await showThemeImportSheet(
      context,
      data: widget.data,
      link: link,
      onImport: (theme) async {
        await _persistTheme(theme);
        if (!mounted) return;
        setState(() => _storedThemes.add(theme));
        await _openTheme(theme);
      },
    );
  }

  Future<void> _renameTheme(UserTheme theme, String name) async {
    setState(() => theme.name = name);
    await _persistTheme(theme);
  }

  Future<void> _openTheme(UserTheme theme) async {
    final openTheme = theme.isBuiltin ? _builtin : theme;
    await context.push(
      "/theme",
      extra: ThemeScreenArgs(
        theme: openTheme,
        onUse: (id) => _setSelected(id),
        onDelete: (id) async {
          await _deleteTheme(id);
          if (!mounted) return;
          setState(() {
            _storedThemes.removeWhere((t) => t.id == id);
            if (_selectedId == id) {
              _selectedId = _builtin.id;
            }
          });
          if (isBuiltinThemeId(_selectedId)) {
            await _selectBuiltin();
          }
        },
        onChanged: () {
          _persistTheme(theme);
          setState(() {});
        },
      ),
    );
    if (!mounted) return;
    setState(() {});
  }

  /// A labelled block of rows: the label, 12, then rows 8 apart
  Widget _section(String label, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          label,
          style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: rows,
        ),
      ],
    );
  }

  Widget _checkMark() {
    // The design marks the selection with a bare check glyph, not a
    // Material checkbox (Figma majesticons:check, 16x16)
    return FirkaIconWidget(
      FirkaIconType.majesticonsLocal,
      "check",
      size: 16,
      color: appStyle.colors.secondary,
    );
  }

  Widget _themeRow(UserTheme theme, {required bool selected}) {
    return GestureDetector(
      onTap: () => _openTheme(theme),
      child: FirkaCard(
        height: 56,
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        left: [
          ThemeSwatchIcon(swatch: theme.swatch, size: 26),
          const SizedBox(width: 10),
          ThemeNameLabel(
            name: theme.name,
            editable: theme.canRename,
            onChanged: (value) => _renameTheme(theme, value),
          ),
        ],
        right: [if (selected) _checkMark()],
      ),
    );
  }

  Widget _actionRow({
    required Object icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: FirkaCard(
        height: 56,
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        left: [
          FirkaIconWidget(
            FirkaIconType.majesticons,
            icon,
            size: 24,
            color: appStyle.colors.accent,
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: appStyle.fonts.B_16SB.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;

    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 21, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: BackHeader(l10n.s_c_my_themes)),
                  Row(
                    spacing: 8,
                    children: [
                      FirkaIconButton(
                        onTap: _createTheme,
                        child: FirkaIconWidget(
                          FirkaIconType.majesticons,
                          Majesticon.plusLine,
                          size: 20,
                          color: appStyle.colors.accent,
                        ),
                      ),
                      FirkaIconButton(
                        onTap: () => showThemeShareSheet(
                          context,
                          theme: _selected,
                          data: widget.data,
                        ),
                        child: FirkaIconWidget(
                          FirkaIconType.majesticons,
                          Majesticon.shareSolid,
                          size: 20,
                          color: appStyle.colors.accent,
                        ),
                      ),
                      FirkaIconButton(
                        onTap: _importTheme,
                        child: FirkaIconWidget(
                          FirkaIconType.majesticons,
                          Majesticon.arrowDownCircleSolid,
                          size: 20,
                          color: appStyle.colors.accent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _loading
                    ? const Center(child: DaveLoading())
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 24),
                        children: [
                          _section(l10n.s_c_themes_current, [
                            _themeRow(_selected, selected: true),
                            if (_selected.canShare)
                              _actionRow(
                                icon: Majesticon.shareSolid,
                                label: l10n.s_c_themes_share_current,
                                onTap: () => showThemeShareSheet(
                                  context,
                                  theme: _selected,
                                  data: widget.data,
                                ),
                              ),
                          ]),
                          const SizedBox(height: 20),
                          _section(l10n.s_c_themes_own, [
                            _themeRow(
                              _builtin,
                              selected: isBuiltinThemeId(_selectedId),
                            ),
                            for (final theme in _ownThemes)
                              _themeRow(
                                theme,
                                selected: theme.id == _selectedId,
                              ),
                            _actionRow(
                              icon: Majesticon.plusLine,
                              label: l10n.s_c_themes_create_new,
                              onTap: _createTheme,
                            ),
                          ]),
                          const SizedBox(height: 20),
                          _section(l10n.s_c_themes_downloaded, [
                            for (final theme in _downloadedThemes)
                              _themeRow(
                                theme,
                                selected: theme.id == _selectedId,
                              ),
                            _actionRow(
                              icon: Majesticon.arrowDownCircleSolid,
                              label: l10n.s_c_themes_import,
                              onTap: _importTheme,
                            ),
                          ]),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
