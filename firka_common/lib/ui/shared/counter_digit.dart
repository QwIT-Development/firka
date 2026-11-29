import 'package:flutter/material.dart';

import 'package:firka_common/ui/theme/style.dart';

class CounterDigitWidget extends StatelessWidget {
  final String c;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const CounterDigitWidget(this.c, {this.style, super.key});

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    return Container(
      width: 18,
      decoration: ShapeDecoration(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        color: style.colors.buttonSecondaryFill,
      ),
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Text(
        c,
        textAlign: TextAlign.center,
        style: style.fonts.H_16px.apply(color: style.colors.textPrimary),
      ),
    );
  }
}
