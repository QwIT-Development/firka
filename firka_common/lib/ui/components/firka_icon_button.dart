import "package:flutter/material.dart";

import "package:firka_common/ui/theme/style.dart";

class FirkaIconButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const FirkaIconButton({
    required this.child,
    this.onTap,
    this.color,
    this.style,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    final button = Container(
      width: 32,
      height: 32,
      padding: const EdgeInsets.all(6),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color ?? style.colors.buttonSecondaryFill,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: style.colors.shadowColor,
            offset: const Offset(0, 1),
            blurRadius: style.colors.shadowBlur.toDouble(),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return button;

    return GestureDetector(onTap: onTap, child: button);
  }
}
