import 'package:firka_common/ui/theme/style.dart';
import 'package:flutter/material.dart';

/// The sheets open right now. They sit on the page's own navigator, under
/// the bottom bar, so the bar can still open the "Több" panel over them.
final _openSheets = <Route<dynamic>>{};

/// Closes every open sheet, so the "Több" panel never opens on top of one.
void closeOpenSheets() {
  for (final route in _openSheets.toList()) {
    if (route.isActive) route.navigator?.removeRoute(route);
  }
  _openSheets.clear();
}

/// A modal sheet with the app's barrier. Its background is see-through,
/// [builder] draws the sheet itself.
Future<T?> showFirkaModalSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool enableDrag = true,
  bool isDismissible = true,
  BoxConstraints? constraints,
}) {
  return showModalBottomSheet<T>(
    context: context,
    elevation: 100,
    isScrollControlled: true,
    enableDrag: enableDrag,
    isDismissible: isDismissible,
    constraints: constraints,
    backgroundColor: Colors.transparent,
    barrierColor: appStyle.colors.a15p,
    builder: builder,
  );
}

Future<void> showFirkaBottomSheet(
  BuildContext context,
  List<Widget> children,
) async {
  Route<dynamic>? sheet;
  showFirkaModalSheet<void>(
    context,
    builder: (BuildContext context) {
      sheet ??= ModalRoute.of(context);
      if (sheet != null) _openSheets.add(sheet!);
      return _sheetBody(context, children);
    },
  ).whenComplete(() => _openSheets.remove(sheet));
}

Widget _sheetBody(BuildContext context, List<Widget> children) => Stack(
  children: [
    Positioned.fill(
      child: GestureDetector(onTap: () => Navigator.of(context).pop()),
    ),
    Padding(
      // A text field in the sheet stays above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Align(
        alignment: AlignmentGeometry.bottomCenter,
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          padding: const EdgeInsets.all(20) - EdgeInsets.only(top: 20),
          decoration: BoxDecoration(
            color: appStyle.colors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SelectionArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    heightFactor: 0,
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: EdgeInsets.only(top: 20),
                      width: 40,
                      height: 4,
                      foregroundDecoration: ShapeDecoration(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadiusGeometry.circular(2),
                        ),
                        color: appStyle.colors.shadowColor,
                      ),
                    ),
                  ),
                  SizedBox(height: 44),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  ],
);
