import 'package:firka_common/ui/theme/style.dart';
import 'package:flutter/material.dart';

/// A section or screen title in the theme's heading font and case.
class Heading extends StatelessWidget {
  final String text;
  final FirkaStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const Heading(
    this.text, {
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final s = style ?? appStyle;
    return Text(
      headingText(text),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      style: s.fonts.H_H2.apply(color: s.colors.textPrimary),
    );
  }
}
