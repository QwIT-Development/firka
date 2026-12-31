import 'package:firka_common/ui/components/heading.dart';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/release_type.dart';
import 'package:firka/core/settings.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/l10n/app_localizations.dart';
import 'package:firka/routing/nav_layout.dart';
import 'package:firka/ui/phone/screens/account/account_screen.dart';
import 'package:firka/ui/phone/widgets/bottom_nav_icon.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:firka/plugins/ui/plugin_view.dart';
import 'package:firka/ui/theme/style.dart';

const navAnim = Duration(milliseconds: 220);

/// Icons and name of a page, the same in the bar and in "Több".
({Uint8List solid, Uint8List line, String label}) _coreItemInfo(
  NavItem item,
  AppLocalizations l10n,
) {
  return switch (item) {
    NavItem.home => (
      solid: Majesticon.homeSolid,
      line: Majesticon.homeLine,
      label: l10n.home,
    ),
    NavItem.grades => (
      solid: Majesticon.bookmarkSolid,
      line: Majesticon.bookmarkLine,
      label: l10n.grades,
    ),
    NavItem.timetable => (
      solid: Majesticon.calendarSolid,
      line: Majesticon.calendarLine,
      label: l10n.timetable,
    ),
    NavItem.absences => (
      solid: Majesticon.timerSolid,
      line: Majesticon.timerLine,
      label: l10n.omissions,
    ),
    NavItem.messages => (
      solid: Majesticon.sendSolid,
      line: Majesticon.sendLine,
      label: l10n.s_n_messages,
    ),
    NavItem.account => (
      solid: Majesticon.userSolid,
      line: Majesticon.userLine,
      label: l10n.s_your_account,
    ),
    NavItem.settings => (
      solid: Majesticon.settingsCogSolid,
      line: Majesticon.settingsCogLine,
      label: l10n.settings_screen,
    ),
  };
}

/// Icons and name of a page, the same in the bar and in "Több": [solid] and
/// [line] for the bar, [tile] for the panel. A plugin screen comes from the
/// manifest, so it has one icon and its title is translated already.
({Widget solid, Widget line, Widget tile, String label}) navEntryInfo(
  NavEntry entry,
  AppLocalizations l10n,
) => switch (entry) {
  CoreNav(:final item) => () {
    final core = _coreItemInfo(item, l10n);
    Widget icon(Uint8List bytes, Color color) =>
        Majesticon(bytes, color: color, size: 24);
    return (
      solid: icon(core.solid, appStyle.colors.accent),
      line: icon(core.line, appStyle.colors.secondary),
      tile: icon(core.solid, appStyle.colors.accent),
      label: core.label,
    );
  }(),
  PluginNav(:final key) => () {
    final screen = initData.plugins.screens.where((s) => s.navKey == key);
    if (screen.isEmpty) {
      return (
        solid: SizedBox.shrink(),
        line: SizedBox.shrink(),
        tile: SizedBox.shrink(),
        label: '',
      );
    }
    Widget icon(Color color) =>
        pluginIcon(screen.first.screen.icon, color: color, size: 24);
    return (
      solid: icon(appStyle.colors.accent),
      line: icon(appStyle.colors.secondary),
      tile: icon(appStyle.colors.accent),
      label: screen.first.screen.title,
    );
  }(),
};

/// What the bar and the panel tell the shell while the user rearranges.
class NavDragCallbacks {
  final void Function(NavEntry item) onStart;
  final void Function(NavEntry item, {required bool toBar, required int index})
  onHover;
  final VoidCallback onDrop;
  final VoidCallback onEnd;

  const NavDragCallbacks({
    required this.onStart,
    required this.onHover,
    required this.onDrop,
    required this.onEnd,
  });
}

/// The six dot grip of the design, the handle a tile is dragged by.
class GripHandle extends StatelessWidget {
  const GripHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(16, 16),
      painter: _GripPainter(appStyle.colors.secondary),
    );
  }
}

class _GripPainter extends CustomPainter {
  final Color color;

  _GripPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const radius = 1.15;
    for (final x in const [6.15, 9.85]) {
      for (final y in const [3.45, 8.0, 12.55]) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GripPainter old) => old.color != color;
}

/// The edit mode shake: a fast, scared tremble, each item a little out of
/// step with the others so they do not move as one block.
class Wiggle extends StatefulWidget {
  final int seed;
  final Widget child;

  const Wiggle({required this.seed, required this.child, super.key});

  @override
  State<Wiggle> createState() => _WiggleState();
}

class _WiggleState extends State<Wiggle> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 90 + widget.seed % 3 * 15),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final direction = widget.seed.isEven ? 1.0 : -1.0;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(direction * (0.5 - _controller.value) * 1.2, 0),
        child: Transform.rotate(
          angle: direction * (_controller.value - 0.5) * 0.05,
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Grows and fades in, so a tile's row does not jump when it changes.
class _AppearingIcon extends StatelessWidget {
  final bool visible;
  final Widget child;

  const _AppearingIcon({required this.visible, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: navAnim,
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        duration: navAnim,
        opacity: visible ? 1 : 0,
        // The gap comes and goes with the icon, a hidden one takes no room
        child: visible
            ? Padding(padding: const EdgeInsets.only(left: 8), child: child)
            : const SizedBox.shrink(),
      ),
    );
  }
}

/// A page's tile in "Több".
class MoreTileView extends StatelessWidget {
  final Widget icon;
  final String label;
  final bool hidden;
  final bool editing;
  final VoidCallback? onTap;

  const MoreTileView({
    required this.icon,
    required this.label,
    this.hidden = false,
    this.editing = false,
    this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      // The card, the dimming and the eye all ease between shown and hidden
      child: TweenAnimationBuilder<Color?>(
        duration: navAnim,
        tween: ColorTween(
          end: hidden
              ? appStyle.colors.card.withAlpha(128)
              : appStyle.colors.card,
        ),
        builder: (context, cardColor, child) => FirkaCard.single(
          height: 56,
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          color: cardColor,
          child: child!,
        ),
        child: Row(
          children: [
            AnimatedOpacity(
              duration: navAnim,
              opacity: hidden ? 0.5 : 1,
              child: icon,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AnimatedOpacity(
                duration: navAnim,
                opacity: hidden ? 0.5 : 1,
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                ),
              ),
            ),
            _AppearingIcon(
              visible: hidden,
              child: FirkaIconWidget(
                FirkaIconType.majesticons,
                Majesticon.eyeOffSolid,
                size: 24,
                color: appStyle.colors.textSecondary,
              ),
            ),
            _AppearingIcon(visible: editing, child: const GripHandle()),
          ],
        ),
      ),
    );
  }
}

/// The news tile's icon, the same in both of its states
final _megaphone = Majesticon(
  Majesticon.megaphoneSolid,
  size: 24,
  color: appStyle.colors.accent,
);

/// A drag that starts at once in edit mode, the dragged copy centered under
/// the finger so the drop zones can read the finger's position.
Widget _draggable({
  required NavEntry item,
  required Size size,
  required Widget child,
  required NavDragCallbacks drag,
}) {
  return Draggable<NavEntry>(
    data: item,
    dragAnchorStrategy: pointerDragAnchorStrategy,
    feedback: Transform.translate(
      offset: Offset(-size.width / 2, -size.height / 2),
      child: Material(
        color: Colors.transparent,
        child: SizedBox.fromSize(
          size: size,
          child: Transform.scale(scale: 1.05, child: child),
        ),
      ),
    ),
    childWhenDragging: Opacity(opacity: 0.3, child: child),
    onDragStarted: () => drag.onStart(item),
    onDragEnd: (_) => drag.onEnd(),
    child: child,
  );
}

/// The "Több" panel. It slides up above the bottom bar, which stays visible,
/// so pages can be dragged between the two.
class MorePanel extends StatefulWidget {
  final AppInitialization data;
  final NavLayout layout;
  final bool editing;
  final VoidCallback onToggleEdit;
  final VoidCallback onClose;
  final void Function(NavEntry item) onOpen;
  final NavDragCallbacks drag;

  /// Pulling the handle or the title moves the whole panel
  final GestureDragUpdateCallback onPull;
  final GestureDragEndCallback onPullEnd;

  /// The height of the page the panel sits at the bottom of, so its
  /// background goes on with the page's gradient instead of one flat color
  final double pageHeight;

  const MorePanel({
    required this.data,
    required this.layout,
    required this.editing,
    required this.onToggleEdit,
    required this.onClose,
    required this.onOpen,
    required this.drag,
    required this.onPull,
    required this.onPullEnd,
    required this.pageHeight,
    super.key,
  });

  @override
  State<MorePanel> createState() => _MorePanelState();
}

class _MorePanelState extends State<MorePanel> {
  static const _gap = 8.0;
  static const _tileHeight = 56.0;

  final _gridKey = GlobalKey();
  var _debugCounter = 0;

  /// The slot under the finger, row by row, two to a row.
  int _slotAt(Offset global, double tileWidth) {
    final box = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return 0;
    final local = box.globalToLocal(global);
    final col = local.dx < tileWidth + _gap / 2 ? 0 : 1;
    final row = max(0, (local.dy / (_tileHeight + _gap)).floor());
    return row * 2 + col;
  }

  Widget _pullArea(Widget child) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragUpdate: widget.onPull,
    onVerticalDragEnd: widget.onPullEnd,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    final items = widget.editing ? widget.layout.more : widget.layout.shownMore;

    final gradient = appStyle.colors.backgroundLinearGradient;
    return Container(
      decoration: BoxDecoration(
        color: gradient == null ? appStyle.colors.background : null,
        gradient: gradient == null
            ? null
            : LinearGradient(
                begin: gradient.begin,
                end: gradient.end,
                colors: gradient.colors,
                transform: _PageSpan(widget.pageHeight),
              ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: AnimatedSize(
        duration: navAnim,
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              _pullArea(
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: appStyle.colors.shadowColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                spacing: 16,
                children: [
                  Expanded(child: _pullArea(Heading(l10n.other))),
                  GestureDetector(
                    onTap: widget.onToggleEdit,
                    child: AnimatedSwitcher(
                      duration: navAnim,
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: animation,
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: FirkaIconWidget(
                        key: ValueKey(widget.editing),
                        FirkaIconType.majesticons,
                        widget.editing
                            ? Majesticon.saveSolid
                            : Majesticon.editPen2Solid,
                        size: 24,
                        color: appStyle.colors.accent,
                      ),
                    ),
                  ),
                ],
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final tileWidth = (constraints.maxWidth - _gap) / 2;
                  final newsHidden = Settings.newsTileHidden.value;
                  // Not a page that can go in the bar, so it cannot be
                  // dragged there, but it can still be hidden like the rest.
                  final showNewsTile = widget.editing || !newsHidden;
                  final cellCount = items.length + (showNewsTile ? 1 : 0);
                  final rows = max(1, (cellCount / 2).ceil());
                  final height = rows * _tileHeight + (rows - 1) * _gap;
                  return DragTarget<NavEntry>(
                    onWillAcceptWithDetails: (_) => widget.editing,
                    onMove: (d) => widget.drag.onHover(
                      d.data,
                      toBar: false,
                      index: _slotAt(d.offset, tileWidth),
                    ),
                    onAcceptWithDetails: (_) => widget.drag.onDrop(),
                    builder: (context, _, _) => AnimatedContainer(
                      key: _gridKey,
                      duration: navAnim,
                      curve: Curves.easeOutCubic,
                      height: height,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (final (i, item) in items.indexed)
                            AnimatedPositioned(
                              key: ValueKey(item),
                              duration: navAnim,
                              curve: Curves.easeOutCubic,
                              left: i % 2 * (tileWidth + _gap),
                              top: i ~/ 2 * (_tileHeight + _gap),
                              width: tileWidth,
                              height: _tileHeight,
                              child: _tile(item, tileWidth),
                            ),
                          if (showNewsTile)
                            AnimatedPositioned(
                              key: const ValueKey('news'),
                              duration: navAnim,
                              curve: Curves.easeOutCubic,
                              left: items.length % 2 * (tileWidth + _gap),
                              top: items.length ~/ 2 * (_tileHeight + _gap),
                              width: tileWidth,
                              height: _tileHeight,
                              child: !widget.editing
                                  ? MoreTileView(
                                      icon: _megaphone,
                                      label: l10n.news_title,
                                      onTap: () {
                                        widget.onClose();
                                        context.push('/news');
                                      },
                                    )
                                  : Wiggle(
                                      seed: items.length,
                                      child: MoreTileView(
                                        icon: _megaphone,
                                        label: l10n.news_title,
                                        hidden: newsHidden,
                                        editing: true,
                                        onTap: () async {
                                          await Settings.newsTileHidden.set(
                                            !newsHidden,
                                          );
                                          if (mounted) setState(() {});
                                        },
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  child: Text(
                    'v${widget.data.packageInfo.version}'
                    '${releaseType == ReleaseType.stable ? '' : ' ${releaseType.id}'}',
                    style: appStyle.fonts.B_14R.apply(
                      color: appStyle.colors.textTertiary,
                    ),
                  ),
                  onTap: () async {
                    if (isDebug()) return;
                    if (_debugCounter == 10) {
                      final router = GoRouter.of(context);
                      await Settings.developerOptsEnabled.set(
                        !Settings.developerOptsEnabled.value,
                      );
                      widget.onClose();
                      router.go('/home');
                    } else if (_debugCounter < 10) {
                      _debugCounter++;
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(NavEntry item, double tileWidth) {
    final info = navEntryInfo(item, widget.data.l10n);
    if (!widget.editing) {
      return MoreTileView(
        icon: info.tile,
        label: info.label,
        onTap: () => widget.onOpen(item),
      );
    }
    final view = MoreTileView(
      icon: info.tile,
      label: info.label,
      hidden: widget.layout.hidden.contains(item),
      editing: true,
      onTap: () => toggleNavItemHidden(item),
    );
    return Wiggle(
      seed: item.key.hashCode,
      child: _draggable(
        item: item,
        size: Size(tileWidth, _tileHeight),
        drag: widget.drag,
        child: view,
      ),
    );
  }
}

/// The bottom bar: the user's pages and "Több" last. In edit mode the pages
/// tremble and can be dragged around, or out to "Több".
class NavBarRow extends StatefulWidget {
  final AppInitialization data;
  final NavLayout layout;
  final int currentIndex;
  final bool panelOpen;
  final bool editing;
  final void Function(NavEntry item) onOpen;
  final VoidCallback onMore;
  final VoidCallback? onMoreLongPress;
  final NavDragCallbacks drag;

  const NavBarRow({
    required this.data,
    required this.layout,
    required this.currentIndex,
    required this.panelOpen,
    required this.editing,
    required this.onOpen,
    required this.onMore,
    required this.onMoreLongPress,
    required this.drag,
    super.key,
  });

  @override
  State<NavBarRow> createState() => _NavBarRowState();
}

class _NavBarRowState extends State<NavBarRow> {
  static const _gap = 20.0;
  static const _height = 50.0;

  final _rowKey = GlobalKey();

  double _labelWidth(String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: appStyle.fonts.B_14R),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    final bar = widget.layout.bar;
    // "Több" counts as where the user is while its panel is open, or on a
    // page that is not in the bar
    final onBarPage = bar.any((i) => i.branch == widget.currentIndex);
    final moreActive = widget.panelOpen || !onBarPage;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Each item as wide as its label, 48 at least, 20 apart, centered
        final widths = [
          for (final i in bar)
            max(48.0, _labelWidth(navEntryInfo(i, l10n).label)),
          max(48.0, _labelWidth(l10n.other)),
        ];
        final groupWidth =
            widths.reduce((a, b) => a + b) + (widths.length - 1) * _gap;
        final lefts = <double>[];
        var x = (constraints.maxWidth - groupWidth) / 2;
        for (final w in widths) {
          lefts.add(x);
          x += w + _gap;
        }

        /// The bar position closest to [dx], "Több" excluded.
        int indexAt(double dx) {
          for (var i = 0; i < bar.length; i++) {
            if (dx < lefts[i] + widths[i] / 2) return i;
          }
          return bar.length;
        }

        return DragTarget<NavEntry>(
          onWillAcceptWithDetails: (_) => widget.editing,
          onMove: (d) {
            final box =
                _rowKey.currentContext?.findRenderObject() as RenderBox?;
            if (box == null) return;
            widget.drag.onHover(
              d.data,
              toBar: true,
              index: indexAt(box.globalToLocal(d.offset).dx),
            );
          },
          onAcceptWithDetails: (_) => widget.drag.onDrop(),
          builder: (context, _, _) => SizedBox(
            key: _rowKey,
            height: _height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final (i, item) in bar.indexed)
                  AnimatedPositioned(
                    key: ValueKey(item),
                    duration: navAnim,
                    curve: Curves.easeOutCubic,
                    left: lefts[i],
                    top: 0,
                    width: widths[i],
                    height: _height,
                    child: _item(item, widths[i]),
                  ),
                AnimatedPositioned(
                  key: const ValueKey('more'),
                  duration: navAnim,
                  curve: Curves.easeOutCubic,
                  left: lefts.last,
                  top: 0,
                  width: widths.last,
                  height: _height,
                  child: BottomNavIconWidget(
                    widget.onMore,
                    moreActive,
                    ProfileAvatar(
                      picture: widget.data.profilePicture,
                      name: profileDisplayName(
                        widget.data.client?.cache.findStudentOrNull()?.name ??
                            '',
                      ),
                      size: 22,
                    ),
                    l10n.other,
                    onLongPress: widget.editing ? null : widget.onMoreLongPress,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _item(NavEntry item, double slot) {
    final info = navEntryInfo(item, widget.data.l10n);
    final active = !widget.panelOpen && item.branch == widget.currentIndex;
    final view = BottomNavIconWidget(
      widget.editing ? () {} : () => widget.onOpen(item),
      active,
      active ? info.solid : info.line,
      info.label,
    );
    if (!widget.editing) return view;
    return Wiggle(
      seed: item.key.hashCode,
      child: _draggable(
        item: item,
        size: Size(slot, _height),
        drag: widget.drag,
        child: view,
      ),
    );
  }
}

/// Stretches a top-to-bottom gradient from the panel's own height to the
/// page's, keeping the bottoms together, so the panel shows the part of the
/// page gradient that is behind it
class _PageSpan extends GradientTransform {
  final double pageHeight;

  const _PageSpan(this.pageHeight);

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    if (bounds.height <= 0 || pageHeight <= bounds.height) {
      return Matrix4.identity();
    }
    return Matrix4.translationValues(0, bounds.bottom, 0)
      ..scaleByDouble(1, pageHeight / bounds.height, 1, 1)
      ..translateByDouble(0, -bounds.bottom, 0, 1);
  }
}
