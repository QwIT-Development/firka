import 'package:flutter/material.dart';

/// Android's stretch and glow at the ends of a list are off everywhere.
class FirkaScrollBehavior extends MaterialScrollBehavior {
  const FirkaScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
