import 'package:firka/app/app_state.dart';
import 'package:firka/core/swear_generator.dart';
import 'package:firka/ui/components/firka_popup.dart';
import 'package:firka/ui/shared/dave_mascot.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Tells the user the failure is on eKréta's side, not Firka's. [err] goes
/// along to the feedback screen when they report it.
void showErrorBottomSheet(BuildContext context, String err) {
  final l10n = initData.l10n;
  // picked once, so it doesn't change if the sheet rebuilds
  final insult = generateSwearSentence();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: appStyle.colors.a15p,
    builder: (sheetContext) => Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        32,
        20,
        16 + MediaQuery.viewPaddingOf(sheetContext).bottom,
      ),
      decoration: BoxDecoration(
        color: appStyle.colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const DaveMascot(width: 40, height: 40),
          const SizedBox(height: 16),
          Text(
            l10n.kreta_error_kicker,
            textAlign: TextAlign.center,
            style: appStyle.fonts.H_16px.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            insult,
            textAlign: TextAlign.center,
            style: appStyle.fonts.H_H2.apply(color: appStyle.colors.accent),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.kreta_error_body,
            textAlign: TextAlign.center,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          popupButton(
            label: l10n.kreta_error_ok,
            color: appStyle.colors.accent,
            onTap: () => Navigator.of(sheetContext).pop(),
          ),
          const SizedBox(height: 8),
          popupButton(
            label: l10n.kreta_error_report,
            color: appStyle.colors.buttonSecondaryFill,
            onTap: () {
              Navigator.of(sheetContext).pop();
              context.push('/feedback', extra: err);
            },
          ),
        ],
      ),
    ),
  );
}
