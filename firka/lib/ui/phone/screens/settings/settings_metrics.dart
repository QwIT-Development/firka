import "package:flutter/widgets.dart";

const settingsDesignWidth = 376.0;
const settingsItemHeight = 56.0;
const settingsItemRounding = 16.0;
const settingsItemGap = 10.0;
const settingsItemPadding = EdgeInsets.symmetric(horizontal: 16);
const settingsItemMargin = EdgeInsets.only(bottom: settingsItemGap);

double settingsScale(BuildContext context) =>
    MediaQuery.sizeOf(context).width / settingsDesignWidth;
