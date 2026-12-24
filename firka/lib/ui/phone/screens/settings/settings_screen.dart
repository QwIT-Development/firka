import 'package:firka_common/ui/components/heading.dart';
import 'dart:math';
import 'dart:async';

import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:firka/core/bloc/app_icon_picker_cubit.dart';
import 'package:firka/core/bloc/theme_cubit.dart';
import 'package:firka/l10n/app_localizations.dart';
import 'package:firka/plugins/settings/plugins_page.dart';
import 'package:firka/core/settings/setting.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/core/settings/settings_ui.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:firka/ui/phone/pages/extras/firka_toast.dart';
import 'package:firka/ui/phone/widgets/domain_browser_webview.dart';
import 'package:firka_common/ui/components/firka_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:isar_community/isar.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:firka/core/firka_bundle.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/ui/phone/screens/grade_backup/grade_backup_screen.dart';

import 'settings_account_picker.dart';
import 'settings_app_icon_picker.dart';
import 'settings_bool_row.dart';
import 'settings_fcm_status.dart';
import 'settings_metrics.dart';
import 'settings_license_page.dart';
import 'settings_logs.dart';
import 'settings_personalization_view.dart';

/// Redirects that stay in the app, so their row has no "opens a link" arrow
const _inAppRedirects = {
  "feedback",
  "calendar_sync",
  "grade_backup",
  "grade_import",
  "welcome_message",
  "qr_reader",
};

class SettingsScreen extends StatefulWidget {
  final AppInitialization data;
  final List<SettingsUiNode> items;

  /// Opened from the bottom bar, so it has no back arrow
  final bool tab;

  /// Shown in a bottom sheet, which only takes the height it needs
  final bool sheet;

  const SettingsScreen(
    this.data,
    this.items, {
    this.tab = false,
    this.sheet = false,
    super.key,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends FirkaState<SettingsScreen> {
  _SettingsScreenState();

  late List<TokenModel> tokens;
  late final AppIconPickerCubit appIconPickerCubit;
  StreamSubscription<ThemeState>? _themeSub;

  @override
  void initState() {
    super.initState();

    tokens = isarInit.tokenModels.where().sortByUpdatedAtMsDesc().findAllSync();
    appIconPickerCubit = AppIconPickerCubit(Settings.appIcon.value);
    _themeSub = widget.data.themeCubit.stream.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _themeSub?.cancel();
    appIconPickerCubit.close();
    super.dispose();
  }

  String _roundedDoubleString(double value, DoubleSetting setting) {
    return setting.precision == 0
        ? value.toString().split(".")[0]
        : value.toStringAsPrecision(setting.precision) == "0.0"
        ? "0"
        : value.toStringAsPrecision(setting.precision);
  }

  List<Widget> createWidgetTree(
    Iterable<SettingsUiNode> items,
    SettingsRepository settings, {
    bool forceRender = false,
  }) {
    var widgets = List<Widget>.empty(growable: true);
    final scale = settingsScale(context);

    for (var item in items) {
      if (!forceRender && !item.visible()) continue;
      if (item.needsUser && widget.data.client == null) continue;
      if (item is SettingsUiGroup) {
        widgets.addAll(createWidgetTree(item.children, settings));

        continue;
      }
      if (item is SettingsUiPadding) {
        widgets.add(SizedBox(width: item.padding, height: item.padding));

        continue;
      }
      if (item is SettingsUiBackHeader) {
        widgets.add(BackHeader(item.title, back: !widget.tab));

        continue;
      }
      if (item is SettingsUiSubtitle) {
        widgets.add(
          Text(
            item.title,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
        );

        continue;
      }
      if (item is SettingsUiLink) {
        widgets.add(
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.push('/settings', extra: item.children),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: settingsItemGap),
              // one line, shrunk on a narrow screen rather than wrapped
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.title,
                  maxLines: 1,
                  style: appStyle.fonts.B_12R.apply(
                    color: appStyle.colors.textTertiary,
                  ),
                ),
              ),
            ),
          ),
        );

        continue;
      }
      if (item is SettingsUiHeader) {
        widgets.add(
          Text(
            headingText(item.title),
            style: appStyle.fonts.H_H1.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
        );

        continue;
      }
      if (item is SettingsUiMediumHeader) {
        widgets.add(Heading(item.title));

        continue;
      }
      if (item is SettingsUiHeaderSmall) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: settingsItemGap),
            child: Text(
              item.title,
              style: appStyle.fonts.H_14px.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
          ),
        );

        continue;
      }
      if (item is SettingsUiSubGroup) {
        List<Widget> cardWidgets = [];
        // Out of season it is shown greyed out in the theme's faint colors
        final locked = item.redirectTo == "seasonal";

        if (item.iconType != null && item.iconData != null) {
          cardWidgets.add(
            FirkaIconWidget(
              item.iconType!,
              item.iconData!,
              color: locked
                  ? appStyle.colors.textTertiary
                  : appStyle.colors.accent,
            ),
          );
          cardWidgets.add(SizedBox(width: 12 * scale));
        }

        cardWidgets.add(
          item.subtitle == null
              ? Text(
                  item.title,
                  style: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 2,
                  children: [
                    Text(
                      item.title,
                      style: appStyle.fonts.B_16R
                          .apply(
                            color: locked
                                ? appStyle.colors.textSecondary
                                : appStyle.colors.textPrimary,
                          )
                          .copyWith(height: 1.1),
                    ),
                    Text(
                      item.subtitle!,
                      style: appStyle.fonts.B_14R
                          .apply(
                            color: locked
                                ? appStyle.colors.textTertiary
                                : appStyle.colors.textSecondary,
                          )
                          .copyWith(height: 1.1),
                    ),
                  ],
                ),
        );

        widgets.add(
          GestureDetector(
            onTap: () {
              if (item.children.isEmpty && item.redirectTo == null) return;
              if (item.redirectTo == "seasonal") {
                showInfoToast(context, widget.data.l10n.s_seasonal_only_toast);
                return;
              }
              if (item.redirectTo != null && item.redirectTo == "discord") {
                launchUrlString(
                  "https://discord.com/invite/firka-1111649116020285532",
                );
                return;
              } else if (item.redirectTo != null &&
                  item.redirectTo == "privacy") {
                showPrivacyPolicy(context, widget.data);
                return;
              } else if (item.redirectTo == "feedback") {
                context.push('/feedback');
                return;
              } else if (item.redirectTo == "calendar_sync") {
                context.push('/calendar_sync');
                return;
              } else if (item.redirectTo == "grade_backup") {
                context.push('/grade_backup');
                return;
              } else if (item.redirectTo == "welcome_message") {
                context.push('/welcome_message');
                return;
              } else if (item.redirectTo == "qr_reader") {
                context.push('/qr_reader');
                return;
              } else if (item.redirectTo == "grade_import") {
                importGrades(context, widget.data);
                return;
              } else {
                context.push('/settings', extra: item.children);
              }
            },
            child:
                item.redirectTo != null &&
                    !_inAppRedirects.contains(item.redirectTo)
                ? FirkaCard(
                    height: settingsItemHeight * scale,
                    rounding: settingsItemRounding * scale,
                    padding: settingsItemPadding,
                    margin: settingsItemMargin,
                    left: cardWidgets,
                    right: [
                      RotationTransition(
                        turns: AlwaysStoppedAnimation(-45 / 360),
                        child: FirkaIconWidget(
                          FirkaIconType.majesticons,
                          Majesticon.arrowRightSolid,
                          size: 16,
                          color: appStyle.colors.textSecondary,
                        ),
                      ),
                    ],
                  )
                : FirkaCard(
                    height: settingsItemHeight * scale,
                    rounding: settingsItemRounding * scale,
                    padding: settingsItemPadding,
                    margin: settingsItemMargin,
                    left: cardWidgets,
                  ),
          ),
        );

        continue;
      }

      if (item is SettingsUiDouble) {
        final value = settings.get(item.setting);
        var v = _roundedDoubleString(value, item.setting);

        widgets.add(
          GestureDetector(
            child: FirkaCard(
              height: settingsItemHeight * scale,
              rounding: settingsItemRounding * scale,
              padding: settingsItemPadding,
              margin: settingsItemMargin,
              left: [
                item.iconType != null
                    ? Row(
                        children: [
                          FirkaIconWidget(
                            item.iconType!,
                            item.iconData!,
                            color: appStyle.colors.accent,
                          ),
                          SizedBox(width: 4),
                        ],
                      )
                    : SizedBox(),
                Text(
                  item.title,
                  style: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                ),
              ],
              right: [
                Text(
                  v == "0.0" ? "0" : v,
                  style: appStyle.fonts.B_16R.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                ),
              ],
            ),
            onTap: () async {
              showSetDoubleSheet(context, item, value, widget.data, setState);
            },
          ),
        );

        continue;
      }
      if (item is SettingsUiBoolean) {
        widgets.add(buildBoolRow(context, item, settings, setState));

        continue;
      }
      if (item is SettingsUiEnum) {
        final activeIndex = settings.get(item.setting).index;
        for (var i = 0; i < item.optionLabels.length; i++) {
          final selected = i == activeIndex;
          // The design dims the options that are not picked
          final card = FirkaCard(
            height: settingsItemHeight * scale,
            rounding: settingsItemRounding * scale,
            padding: settingsItemPadding,
            margin: settingsItemMargin,
            color: selected ? null : appStyle.colors.card.withAlpha(128),
            left: [
              Text(
                item.optionLabels[i],
                style: (selected ? appStyle.fonts.B_16SB : appStyle.fonts.B_16R)
                    .apply(color: appStyle.colors.textPrimary),
              ),
            ],
            right: [
              if (selected)
                FirkaIconWidget(
                  FirkaIconType.majesticonsLocal,
                  "check",
                  size: 20,
                  color: appStyle.colors.secondary,
                ),
            ],
          );

          widgets.add(
            selected
                ? card
                : GestureDetector(
                    child: card,
                    onTap: () async {
                      await settings.set(item.setting, item.setting.values[i]);
                      setState(() {});
                    },
                  ),
          );
        }

        continue;
      }
      if (item is SettingsUiLicensePage) {
        widgets.add(SettingsLicensePageView(data: widget.data));
        continue;
      }

      if (item is SettingsUiAppIconPreview) {
        widgets.add(SettingsAppIconPreviewView(data: widget.data));

        continue;
      }
      if (item is SettingsUiPersonalization) {
        widgets.add(SettingsPersonalizationView(data: widget.data, item: item));

        continue;
      }
      if (item is SettingsUiAppIconPicker) {
        widgets.add(
          Expanded(
            child: SettingsAppIconPickerView(
              data: widget.data,
              item: item,
              settings: settings,
              setStateOuter: setState,
            ),
          ),
        );

        continue;
      }
      if (item is SettingsUiKretaAccountPicker) {
        widgets.add(
          SettingsAccountPickerView(
            data: widget.data,
            tokens: tokens,
            setStateOuter: setState,
          ),
        );
        continue;
      }
      if (item is SettingsUiButton) {
        widgets.add(
          GestureDetector(
            child: FirkaCard(
              height: settingsItemHeight * scale,
              rounding: settingsItemRounding * scale,
              padding: settingsItemPadding,
              margin: settingsItemMargin,
              left: [
                item.iconType != null
                    ? Row(
                        children: [
                          FirkaIconWidget(
                            item.iconType!,
                            item.iconData!,
                            color: appStyle.colors.accent,
                          ),
                          SizedBox(width: 8),
                        ],
                      )
                    : SizedBox(),
                Text(
                  item.title,
                  style: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                ),
              ],
            ),
            onTap: () async {
              await item.onTap();
            },
          ),
        );

        continue;
      }
      if (item is SettingsUiPlugins) {
        widgets.add(
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const PluginsPage()),
            ),
            child: FirkaCard(
              height: settingsItemHeight * scale,
              rounding: settingsItemRounding * scale,
              padding: settingsItemPadding,
              margin: settingsItemMargin,
              left: [
                FirkaIconWidget(
                  FirkaIconType.majesticons,
                  Majesticon.puzzleLine,
                  color: appStyle.colors.accent,
                ),
                SizedBox(width: 12 * scale),
                Text(
                  AppLocalizations.of(context)!.pl_title,
                  style: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );

        continue;
      }
      if (item is SettingsUiLogs) {
        widgets.add(SettingsLogsView(data: widget.data));
        continue;
      }
      if (item is SettingsUiFcmStatus) {
        widgets.add(SettingsFcmStatusView(data: widget.data));
        continue;
      }
    }

    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    var body = createWidgetTree(widget.items, widget.data.settings);
    // The icon picker fills the screen and scrolls its own grid, so the page
    // around it must not be a scroll view (two nested ones cut off the end).
    final fillsScreen = widget.items.any((i) => i is SettingsUiAppIconPicker);

    if (widget.sheet) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: body,
      );
    }

    return BlocProvider.value(
      value: appIconPickerCubit,
      child: DefaultAssetBundle(
        bundle: FirkaBundle(),
        child: Scaffold(
          backgroundColor: widget.tab
              ? Colors.transparent
              : appStyle.colors.background,
          body: SafeArea(
            child: Stack(
              children: [
                if (fillsScreen)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 25, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: body,
                    ),
                  )
                else
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 25, 20, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: body,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showSetDoubleSheet(
  BuildContext context,
  SettingsUiDouble item,
  double initialValue,
  AppInitialization data,
  void Function(VoidCallback fn) setStateOuter,
) {
  final setting = item.setting;
  double currentValue = initialValue;

  showFirkaModalSheet(
    context,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.of(context).size.height * 0.13,
    ),
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (BuildContext context, setState) => Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                behavior: HitTestBehavior.opaque,
                child: Container(color: Colors.transparent),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                decoration: BoxDecoration(
                  color: appStyle.colors.card,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: 18.0,
                    right: 16.0,
                    bottom: 30.0,
                    top: 20.0,
                  ),
                  child: Column(
                    children: [
                      Center(
                        child: Text(
                          item.title,
                          style: appStyle.fonts.B_16R.apply(
                            color: appStyle.colors.textPrimary,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 0,
                          horizontal: 40,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            Expanded(
                              // TODO: Make a firka slider
                              child: Slider(
                                min: setting.min,
                                value: currentValue,
                                max: setting.max,
                                divisions: setting.step != null
                                    ? ((setting.max - setting.min) /
                                              setting.step!)
                                          .round()
                                    : null,
                                thumbColor: appStyle.colors.accent,
                                activeColor: appStyle.colors.secondary,
                                inactiveColor: appStyle.colors.a15p,
                                onChanged: (v) async {
                                  var next = setting.step != null
                                      ? (v / setting.step!).round() *
                                            setting.step!
                                      : v;
                                  next = double.parse(
                                    setting.precision == 0
                                        ? next.toString().split(".")[0]
                                        : next.toStringAsPrecision(
                                                setting.precision,
                                              ) ==
                                              "0.0"
                                        ? "0"
                                        : next.toStringAsPrecision(
                                            setting.precision,
                                          ),
                                  );

                                  setState(() {
                                    currentValue = next;
                                  });

                                  await data.settings.set(setting, next);
                                  setStateOuter(() {});
                                },
                              ),
                            ),
                            Text(
                              setting.precision == 0
                                  ? currentValue.toString().split(".")[0]
                                  : currentValue.toStringAsPrecision(
                                          setting.precision,
                                        ) ==
                                        "0.0"
                                  ? "0"
                                  : currentValue.toStringAsPrecision(
                                      setting.precision,
                                    ),
                              style: appStyle.fonts.B_16R.apply(
                                color: appStyle.colors.textPrimary,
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
          ],
        ),
      );
    },
  );
}

/// A bottom sheet of settings rows: the handle, the title and the rows,
/// only as tall as they are.
void showSettingsSheet(
  BuildContext context,
  double height,
  AppInitialization data,
  List<SettingsUiNode> items,
) {
  showFirkaModalSheet(
    context,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.9,
    ),
    builder: (context) => Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        max(40, MediaQuery.viewPaddingOf(context).bottom + 20),
      ),
      decoration: BoxDecoration(
        color: appStyle.colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: appStyle.colors.shadowColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SettingsScreen(data, items, sheet: true),
          ],
        ),
      ),
    ),
  );
}
