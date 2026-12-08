import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:firka_common/ui/theme/style.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';

class BottomNavIconWidget extends StatelessWidget {
  final void Function() onTap;
  final bool active;
  final dynamic icon;
  final String text;
  final VoidCallback? onLongPress;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const BottomNavIconWidget(
    this.onTap,
    this.active,
    this.icon,
    this.text, {
    this.onLongPress,
    this.style,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    // 48 wide like the design, longer labels widen their own item only
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        onLongPress: onLongPress == null
            ? null
            : () {
                HapticFeedback.heavyImpact();
                onLongPress!();
              },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The avatar grows and lights up when active, like the design
            if (icon is Widget)
              SizedBox.square(
                dimension: 24,
                child: Center(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: active ? 1 : 0.5,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: active ? 22 : 20,
                      height: active ? 22 : 20,
                      child: FittedBox(child: icon as Widget),
                    ),
                  ),
                ),
              )
            else
              FirkaIconWidget(
                FirkaIconType.majesticons,
                icon as Uint8List,
                color: active ? style.colors.accent : style.colors.secondary,
                size: 24,
              ),
            const SizedBox(height: 8),
            FittedBox(
              alignment: Alignment.bottomCenter,
              fit: BoxFit.scaleDown,
              clipBehavior: Clip.none,
              child: Text(
                text,
                style: style.fonts.B_14R.apply(
                  color: active
                      ? style.colors.textPrimary
                      : style.colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
