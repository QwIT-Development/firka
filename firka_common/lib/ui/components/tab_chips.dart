import 'package:firka_common/ui/theme/style.dart';
import 'package:flutter/material.dart';

const _tabDuration = Duration(milliseconds: 260);
const _chipGap = 8.0;
const _chipPadding = 16.0;

/// A row of chips with one green pill that slides to the picked one.
class TabChips extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  const TabChips({
    required this.labels,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  double _width(String label) {
    // measured in the bold style so a chip keeps its width when picked
    final painter = TextPainter(
      text: TextSpan(text: label, style: appStyle.fonts.B_14SB),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return painter.width + 2 * _chipPadding;
  }

  @override
  Widget build(BuildContext context) {
    final widths = [for (final label in labels) _width(label)];
    var left = 0.0;
    for (var i = 0; i < selected; i++) {
      left += widths[i] + _chipGap;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        height: 36,
        width:
            widths.fold<double>(0, (sum, w) => sum + w) +
            _chipGap * (labels.length - 1),
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: _tabDuration,
              curve: Curves.easeOutCubic,
              left: left,
              top: 0,
              bottom: 0,
              width: widths[selected],
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: appStyle.colors.accent,
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
            Row(
              spacing: _chipGap,
              children: [
                for (final (i, label) in labels.indexed)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(i),
                    child: SizedBox(
                      width: widths[i],
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: _tabDuration,
                          style: i == selected
                              ? appStyle.fonts.B_14SB.apply(
                                  color: appStyle.colors.textPrimaryLight,
                                )
                              : appStyle.fonts.B_14R.apply(
                                  color: appStyle.colors.textSecondary,
                                ),
                          child: Text(label),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The page of a [TabChips] tab. A new page slides in from the side of the
/// chip it was picked from, in step with the pill.
class TabPage extends StatefulWidget {
  final int index;
  final Widget child;

  /// Fill the space given instead of being as tall as the page
  final bool expand;

  const TabPage({
    required this.index,
    required this.child,
    this.expand = false,
    super.key,
  });

  @override
  State<TabPage> createState() => _TabPageState();
}

class _TabPageState extends State<TabPage> {
  var _forward = true;

  @override
  void didUpdateWidget(TabPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _forward = widget.index > oldWidget.index;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _tabDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        fit: widget.expand ? StackFit.expand : StackFit.loose,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        final incoming = child.key == ValueKey(widget.index);
        final from = Offset(incoming == _forward ? 0.25 : -0.25, 0);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: from, end: Offset.zero).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(key: ValueKey(widget.index), child: widget.child),
    );
  }
}
