import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_svg/svg.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

import 'package:firka_common/ui/theme/style.dart';

class BubbleTest extends StatelessWidget {
  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;
  const BubbleTest({this.style, super.key});

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    return Stack(
      children: [
        SvgPicture.asset(
          "assets/images/bubble.svg",
          color: style.colors.buttonSecondaryFill,
          width: 24,
          height: 24,
        ),
        Transform.translate(
          offset: Offset(2, 4),
          child: FirkaIconWidget(
            FirkaIconType.majesticons,
            Majesticon.editPen4Solid,
            color: style.colors.accent,
            size: 16,
          ),
        ),
      ],
    );
  }
}
