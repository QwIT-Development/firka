import 'package:firka_common/ui/components/filled_circle.dart';
import 'package:flutter/material.dart';

/// An icon on a faint circle of its own color, the leading icon of cards and
/// sheets.
class TintedIconCircle extends StatelessWidget {
  final Color color;
  final Widget icon;
  final double diameter;

  const TintedIconCircle({
    required this.color,
    required this.icon,
    this.diameter = 36,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return FilledCircle(
      diameter: diameter,
      color: color.withAlpha(38),
      child: icon,
    );
  }
}
