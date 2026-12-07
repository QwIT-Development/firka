import 'package:firka_calendar/firka_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/firka_bundle.dart';
import 'package:firka/core/image_preloader.dart';
import 'package:firka/core/settings.dart';
import 'package:firka/core/settings/setting.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/core/settings/settings_ui.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/services/calendar_sync_service.dart';
import 'package:firka/ui/components/firka_popup.dart';
import 'package:firka/ui/phone/pages/extras/firka_toast.dart';
import 'package:firka/ui/phone/screens/settings/settings_bool_row.dart';
import 'package:firka/ui/phone/screens/settings/settings_metrics.dart';
import 'package:firka/ui/shared/back_header.dart';
import 'package:firka/ui/shared/delayed_spinner.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_card.dart';

class CalendarSyncScreen extends StatefulWidget {
  final AppInitialization data;

  const CalendarSyncScreen(this.data, {super.key});

  @override
  State<CalendarSyncScreen> createState() => _CalendarSyncScreenState();
}

class _CalendarSyncScreenState extends FirkaState<CalendarSyncScreen> {
  bool? _granted;
  List<DeviceCalendar>? _calendars;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Calendar access may have been granted in the system settings meanwhile
    _lifecycle = AppLifecycleListener(onResume: _checkPermission);
    _checkPermission();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    final granted = await Permission.calendarFullAccess.isGranted;
    if (mounted) setState(() => _granted = granted);
    if (granted) await _loadCalendars();
  }

  Future<void> _requestPermission() async {
    final status = await Permission.calendarFullAccess.request();
    if (status.isPermanentlyDenied) {
      await openAppSettings();
      return;
    }
    if (mounted) setState(() => _granted = status.isGranted);
    if (status.isGranted) await _loadCalendars();
  }

  Future<void> _loadCalendars() async {
    try {
      final calendars = await FirkaCalendar.listCalendars();
      if (mounted) setState(() => _calendars = calendars);
    } on PlatformException {
      _showError();
    }
  }

  void _showError() {
    if (mounted) showInfoToast(context, widget.data.l10n.cs_error);
  }

  Future<void> _select(String calendarId) async {
    await CalendarSyncService.selectCalendar(widget.data.client!, calendarId);
    if (mounted) setState(() {});
  }

  Future<void> _createCalendar() async {
    final l10n = widget.data.l10n;
    final result = await showInputPopup(
      context,
      icon: Majesticon.calendarPlusSolid,
      title: l10n.cs_new_calendar,
      initialValue: 'Firka',
      saveLabel: l10n.save,
      cancelLabel: l10n.cancel,
    );
    final name = result?.value?.trim() ?? '';
    if (name.isEmpty) return;
    try {
      final id = await FirkaCalendar.createCalendar(
        name,
        appStyle.colors.accent.toARGB32(),
      );
      await _loadCalendars();
      await _select(id);
    } on PlatformException {
      _showError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    final notificationsOn = Settings.notifyAll.value;

    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ..._calendarSection(),
        const SizedBox(height: 20),
        _sectionTitle(l10n.cs_location, l10n.cs_location_desc),
        _Segmented(
          setting: SettingsRegistry.calendarSyncLocation,
          labels: [l10n.cs_location_place, l10n.cs_location_description],
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 20),
        _sectionTitle(l10n.cs_cancelled, l10n.cs_cancelled_desc),
        _Segmented(
          setting: SettingsRegistry.calendarSyncCancelled,
          labels: [l10n.cs_cancelled_delete, l10n.cs_cancelled_free],
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 20),
        Text(
          l10n.cs_settings,
          style: appStyle.fonts.B_14SB.apply(
            color: appStyle.colors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        buildBoolRow(
          context,
          SettingsUiBoolean(
            null,
            null,
            l10n.cs_mark_tests,
            SettingsRegistry.calendarSyncMarkTests,
            always,
          ),
          widget.data.settings,
          setState,
        ),
      ],
    );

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
                l10n.s_calendar_sync,
                style: appStyle.fonts.H_H1.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.cs_desc,
                style: appStyle.fonts.B_16R.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 40),
              _illustration(),
              const SizedBox(height: 40),
              if (!notificationsOn)
                FirkaCard(
                  padding: const EdgeInsets.all(16),
                  margin: settingsItemMargin,
                  rounding: settingsItemRounding,
                  left: [
                    Expanded(
                      child: Text(
                        l10n.cs_notifications_required,
                        style: appStyle.fonts.B_16R.apply(
                          color: appStyle.colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              notificationsOn
                  ? controls
                  : IgnorePointer(
                      child: Opacity(opacity: 0.4, child: controls),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _illustration() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: appStyle.colors.a15p,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: FirkaIconWidget(
            FirkaIconType.majesticons,
            Majesticon.calendarSolid,
            size: 36,
            color: appStyle.colors.accent,
          ),
        ),
        const SizedBox(width: 16),
        Icon(Icons.sync_alt, size: 20, color: appStyle.colors.secondary),
        const SizedBox(width: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image(
            image: PreloadedImageProvider(
              FirkaBundle(),
              'assets/images/icons/${Settings.appIcon.value}.webp',
            ),
            width: 64,
            height: 64,
          ),
        ),
      ],
    );
  }

  List<Widget> _calendarSection() {
    final l10n = widget.data.l10n;
    final scale = settingsScale(context);

    if (_granted == false) {
      return [
        GestureDetector(
          onTap: _requestPermission,
          child: _row(
            scale,
            left: [
              FirkaIconWidget(
                FirkaIconType.majesticons,
                Majesticon.lockSolid,
                color: appStyle.colors.accent,
              ),
              SizedBox(width: 12 * scale),
              Text(
                l10n.cs_permission,
                style: appStyle.fonts.B_16SB.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ];
    }

    final calendars = _calendars;
    if (calendars == null) {
      return [const Center(child: DelayedSpinnerWidget())];
    }

    final selectedId = Settings.calendarSyncCalendarId.value;
    return [
      Text(
        l10n.cs_pick_calendar,
        style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
      ),
      const SizedBox(height: 10),
      for (final calendar in calendars)
        GestureDetector(
          // Tapping the picked calendar again turns the sync off
          onTap: () => _select(calendar.id == selectedId ? '' : calendar.id),
          child: _row(
            scale,
            left: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Color(calendar.color),
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 12 * scale),
              Text(
                calendar.name,
                style:
                    (calendar.id == selectedId
                            ? appStyle.fonts.B_16SB
                            : appStyle.fonts.B_16R)
                        .apply(color: appStyle.colors.textPrimary),
              ),
            ],
            right: [
              if (calendar.id == selectedId)
                FirkaIconWidget(
                  FirkaIconType.majesticonsLocal,
                  'check',
                  size: 20,
                  color: appStyle.colors.secondary,
                ),
            ],
          ),
        ),
      GestureDetector(
        onTap: _createCalendar,
        child: _row(
          scale,
          left: [
            FirkaIconWidget(
              FirkaIconType.majesticons,
              Majesticon.calendarPlusSolid,
              color: appStyle.colors.accent,
            ),
            SizedBox(width: 12 * scale),
            Text(
              l10n.cs_new_calendar,
              style: appStyle.fonts.B_16R.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _row(
    double scale, {
    required List<Widget> left,
    List<Widget> right = const [],
  }) {
    return FirkaCard(
      height: settingsItemHeight * scale,
      rounding: settingsItemRounding * scale,
      padding: settingsItemPadding,
      margin: settingsItemMargin,
      left: left,
      right: right,
    );
  }

  Widget _sectionTitle(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            title,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
          Text(
            description,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Segmented<T extends Enum> extends StatelessWidget {
  final EnumSetting<T> setting;
  final List<String> labels;
  final VoidCallback onChanged;

  const _Segmented({
    required this.setting,
    required this.labels,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = Settings.get(setting);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: appStyle.colors.card,
        borderRadius: BorderRadius.circular(settingsItemRounding),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () async {
                  await Settings.set(setting, setting.values[i]);
                  onChanged();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected.index == i
                        ? appStyle.colors.a15p
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    labels[i],
                    style: selected.index == i
                        ? appStyle.fonts.B_16SB.apply(
                            color: appStyle.colors.textPrimary,
                          )
                        : appStyle.fonts.B_16R.apply(
                            color: appStyle.colors.textSecondary,
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
