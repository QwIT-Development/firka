import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:firka/ui/theme/style.dart';
import 'package:firka/ui/shared/firka_icon.dart';

class BottomNavIconWidget extends StatelessWidget {
  final void Function() onTap;
  final bool active;
  final dynamic icon;
  final String text;
  final bool isProfilePicture;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const BottomNavIconWidget(
    this.onTap,
    this.active,
    this.icon,
    this.text, {
    this.isProfilePicture = false,
    this.style,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isProfilePicture && icon != null)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image: MemoryImage(icon as Uint8List),
                    fit: BoxFit.cover,
                  ),
                ),
              )
            else
              FirkaIconWidget(
                FirkaIconType.majesticons,
                icon as Uint8List,
                color: active
                    ? style.colors.accent
                    : style.colors.secondary.withAlpha(128),
                size: 24,
              ),
            const SizedBox(height: 2),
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
