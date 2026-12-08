import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka_common/core/settings/settings_ui.dart';
import 'package:firka_common/core/state/firka_state.dart';
import 'package:firka/services/grade_backup_service.dart';
import 'package:firka/ui/phone/pages/extras/firka_toast.dart';
import 'package:firka/ui/phone/screens/settings/settings_bool_row.dart';
import 'package:firka/ui/phone/screens/settings/settings_metrics.dart';
import 'package:firka/ui/phone/screens/settings/settings_segmented.dart';
import 'package:firka/ui/phone/screens/settings/settings_toggle.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_card.dart';

final _logger = Logger('GradeBackupScreen');

Future<void> exportGrades(BuildContext context, AppInitialization data) async {
  final client = data.client;
  if (client == null) return;

  try {
    try {
      // Fills the backup with the current grades, which it only sees on a sync
      await client.getGrades();
    } catch (e) {
      _logger.info('Grades not refreshed before export: $e');
    }
    if (await GradeBackupService.export(client.cache.token) &&
        context.mounted) {
      showInfoToast(context, data.l10n.gb_exported);
    }
  } catch (e, st) {
    _logger.warning('Export failed', e, st);
    if (context.mounted) showInfoToast(context, data.l10n.gb_export_error);
  }
}

Future<void> importGrades(BuildContext context, AppInitialization data) async {
  final client = data.client;
  if (client == null) return;

  final int? count;
  try {
    count = await GradeBackupService.import(client.cache.token);
  } catch (e, st) {
    _logger.warning('Import failed', e, st);
    if (context.mounted) showInfoToast(context, data.l10n.gb_import_error);
    return;
  }
  if (count == null) return;
  if (context.mounted) showInfoToast(context, data.l10n.gb_imported(count));

  try {
    // The imported grades join the cache with the next download
    await client.getGrades();
  } catch (e) {
    _logger.info('Grades not refreshed after import: $e');
  }
}

class GradeBackupScreen extends StatefulWidget {
  final AppInitialization data;

  const GradeBackupScreen(this.data, {super.key});

  @override
  State<GradeBackupScreen> createState() => _GradeBackupScreenState();
}

class _GradeBackupScreenState extends FirkaState<GradeBackupScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    final scale = settingsScale(context);
    final auto = Settings.gradeBackupAuto.value;

    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BackHeader(l10n.s_extras),
              const SizedBox(height: 16),
              Text(
                l10n.s_save_grades,
                style: appStyle.fonts.H_H1.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.gb_desc,
                style: appStyle.fonts.B_16R.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => exportGrades(context, widget.data),
                child: _row(scale, l10n.gb_export),
              ),
              GestureDetector(
                onTap: () => importGrades(context, widget.data),
                child: _row(scale, l10n.gb_import),
              ),
              _row(
                scale,
                l10n.gb_location,
                right: [
                  Text(
                    l10n.gb_location_device,
                    style: appStyle.fonts.B_14R.apply(
                      color: appStyle.colors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _header(l10n.gb_auto),
              buildBoolRow(
                context,
                SettingsUiBoolean(
                  FirkaIconType.majesticons,
                  Majesticon.saveSolid,
                  l10n.gb_auto,
                  SettingsRegistry.gradeBackupAuto,
                  always,
                ),
                widget.data.settings,
                setState,
              ),
              _disabledUnless(
                auto,
                SettingsSegmented(
                  setting: SettingsRegistry.gradeBackupInterval,
                  labels: [l10n.gb_monthly, l10n.gb_semester, l10n.gb_year_end],
                  onChanged: () => setState(() {}),
                ),
              ),
              const SizedBox(height: 20),
              _header(l10n.gb_options),
              // Year-end grades are always kept, they are what Kréta drops
              _disabledUnless(
                false,
                _row(
                  scale,
                  l10n.gb_year_end_grades,
                  right: [
                    SettingsToggle(
                      value: true,
                      scale: scale,
                      onChanged: (_) {},
                    ),
                  ],
                ),
              ),
              buildBoolRow(
                context,
                SettingsUiBoolean(
                  null,
                  null,
                  l10n.gb_half_year_grades,
                  SettingsRegistry.gradeBackupHalfYear,
                  always,
                ),
                widget.data.settings,
                setState,
              ),
              buildBoolRow(
                context,
                SettingsUiBoolean(
                  null,
                  null,
                  l10n.gb_all_grades,
                  SettingsRegistry.gradeBackupAll,
                  always,
                ),
                widget.data.settings,
                setState,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(double scale, String title, {List<Widget> right = const []}) {
    return FirkaCard(
      height: settingsItemHeight * scale,
      rounding: settingsItemRounding * scale,
      padding: settingsItemPadding,
      margin: settingsItemMargin,
      left: [
        Text(
          title,
          style: appStyle.fonts.B_16SB.apply(
            color: appStyle.colors.textPrimary,
          ),
        ),
      ],
      right: right,
    );
  }

  Widget _header(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
      ),
    );
  }

  Widget _disabledUnless(bool enabled, Widget child) {
    if (enabled) return child;
    return IgnorePointer(child: Opacity(opacity: 0.4, child: child));
  }
}
