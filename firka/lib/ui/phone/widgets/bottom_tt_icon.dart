import 'package:firka/core/extensions.dart';
import 'package:firka/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

import 'package:firka/ui/theme/style.dart';

class BottomTimeTableNavIconWidget extends StatelessWidget {
  final AppLocalizations l10n;
  final void Function() onTap;
  final bool active;
  final DateTime? date;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const BottomTimeTableNavIconWidget(
    this.l10n,
    this.onTap,
    this.active,
    this.date, {
    this.style,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        onTap();
      },
      child: Container(
        width: 40,
        height: 54,
        decoration: ShapeDecoration(
          shadows: active
              ? [
                  BoxShadow(
                    color: style.colors.shadowColor,
                    offset: const Offset(0, 1),
                  ),
                ]
              : [],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          color: active
              ? style.colors.buttonSecondaryFill
              : Colors.transparent,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: date != null
                ? [
                    Text(
                      date!.format(l10n, FormatMode.da),
                      style: style.fonts.H_16px.apply(
                        color: active
                            ? style.colors.textPrimary
                            : style.colors.textTertiary,
                      ),
                    ),
                    Text(
                      date!.format(l10n, FormatMode.dd),
                      style: style.fonts.B_16R.apply(
                        color: active
                            ? style.colors.textSecondary
                            : style.colors.textTertiary,
                      ),
                    ),
                  ]
                : [],
          ),
        ),
      ),
    );
  }
}
