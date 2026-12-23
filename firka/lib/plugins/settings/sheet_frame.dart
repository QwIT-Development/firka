import 'package:firka/l10n/app_localizations.dart';
import 'dart:math';

import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_bottom_sheet.dart';
import 'package:flutter/material.dart';

/// A modal sheet with a title and scrollable content, as tall as it needs.
/// [footer] stays below the content, so it is reachable without scrolling.
/// The caller pops the sheet with the result; tapping outside leaves it null.
Future<T?> showPluginSheet<T>(
  BuildContext context, {
  required String title,
  required List<Widget> children,
  Widget? footer,
}) {
  return showFirkaModalSheet<T>(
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
        max(24, MediaQuery.viewPaddingOf(context).bottom + 20),
      ),
      decoration: BoxDecoration(
        color: appStyle.colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  SizedBox(height: 6),
                  Text(
                    title,
                    style: appStyle.fonts.H_18px.apply(
                      color: appStyle.colors.textPrimary,
                    ),
                  ),
                  ...children,
                ],
              ),
            ),
          ),
          if (footer != null) ...[SizedBox(height: 12), footer],
        ],
      ),
    ),
  );
}

/// A pill button of a sheet
class SheetButton extends StatelessWidget {
  final String label;
  final Color fill;
  final TextStyle textStyle;
  final VoidCallback onTap;

  const SheetButton({
    required this.label,
    required this.fill,
    required this.textStyle,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(label, style: textStyle),
      ),
    ),
  );
}

/// Cancel, and a confirm button that pops the sheet with [result]()
class SheetButtons extends StatelessWidget {
  final String confirmLabel;
  final Object? Function() result;

  const SheetButtons({
    required this.confirmLabel,
    required this.result,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final plain = appStyle.fonts.B_16SB.apply(
      color: appStyle.colors.textPrimary,
    );
    final filled = appStyle.fonts.B_16SB.apply(
      color: appStyle.colors.buttonSecondaryFill,
    );

    return Row(
      spacing: 12,
      children: [
        SheetButton(
          label: l10n.cancel,
          fill: appStyle.colors.card,
          textStyle: plain,
          onTap: () => Navigator.pop(context),
        ),
        SheetButton(
          label: confirmLabel,
          fill: appStyle.colors.accent,
          textStyle: filled,
          onTap: () => Navigator.pop(context, result()),
        ),
      ],
    );
  }
}
