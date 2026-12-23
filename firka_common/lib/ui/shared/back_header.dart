import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:flutter/material.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

/// The back arrow and title at the top of a screen. The arrow and the title
/// are one tap target, so tapping the text goes back too.
///
/// A list screen names itself in the header. A detail screen (a theme, a
/// subject) has its own title below, so its header is [BackHeader.link]: a
/// small link back to where it came from.
class BackHeader extends StatelessWidget {
  final String title;
  final bool link;

  /// False on a page opened from the bottom bar, there is nowhere to go back
  /// to, so only the title shows.
  final bool back;

  /// Defaults to popping the current route.
  final VoidCallback? onTap;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const BackHeader(
    this.title, {
    this.onTap,
    this.style,
    this.back = true,
    super.key,
  }) : link = false;

  const BackHeader.link(this.title, {this.onTap, this.style, super.key})
    : link = true,
      back = true;

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    if (!back) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          headingText(title),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.fonts.H_H2.apply(color: style.colors.textPrimary),
        ),
      );
    }
    // Only the arrow and title are tappable, not the rest of the row
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap ?? () => Navigator.of(context).pop(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            FirkaIconWidget(
              FirkaIconType.majesticons,
              Majesticon.chevronLeftLine,
              size: 20,
              color: style.colors.textSecondary,
            ),
            Flexible(
              child: Text(
                link ? title : headingText(title),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (link ? style.fonts.B_16R : style.fonts.H_H2).apply(
                  color: style.colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
