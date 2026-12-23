import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka_common/ui/components/firka_bottom_sheet.dart';
import 'package:firka/core/settings.dart';
import 'package:firka/routing/nav_layout.dart';
import 'package:firka/ui/phone/pages/extras/extras.dart';
import 'package:firka/ui/theme/style.dart';

class ShellWithNavBar extends StatefulWidget {
  const ShellWithNavBar({
    super.key,
    required this.navigationShell,
    required this.child,
  });

  final StatefulNavigationShell navigationShell;
  final Widget child;

  @override
  State<ShellWithNavBar> createState() => _ShellWithNavBarState();
}

class _ShellWithNavBarState extends State<ShellWithNavBar> {
  bool _panelOpen = false;
  bool _editing = false;

  /// The layout as it would be if the dragged page were dropped where the
  /// finger is, so everything moves out of its way while dragging.
  NavLayout? _preview;

  /// How far the panel is pulled down, as a part of its height
  double _pull = 0;
  bool _pulling = false;
  final _panelKey = GlobalKey();

  void _onPull(DragUpdateDetails d) {
    final height = _panelKey.currentContext?.size?.height ?? 1;
    setState(() {
      _pulling = true;
      _pull = (_pull + d.delta.dy / height).clamp(0.0, 1.0);
    });
  }

  void _onPullEnd(DragEndDetails d) {
    final close = _pull > 0.3 || (d.primaryVelocity ?? 0) > 700;
    setState(() {
      _pulling = false;
      _pull = 0;
      if (close) {
        _panelOpen = false;
        _editing = false;
      }
    });
  }

  StatefulNavigationShell get _shell => widget.navigationShell;

  @override
  void initState() {
    super.initState();
    // The app opens on home, which may have been moved to "Több"
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bar = _shown(navLayout.value).bar;
      if (mounted && !bar.any((i) => i.branch == _shell.currentIndex)) {
        _shell.goBranch(_firstBranch(bar));
      }
    });
  }

  /// The layout with only the entries that can be shown now
  NavLayout _shown(NavLayout stored) =>
      stored.resolve(initData.plugins.screens);

  /// Where the user lands in [bar]: home, unless a plugin screen without a
  /// tab yet is first
  int _firstBranch(List<NavEntry> bar) =>
      bar.first is CoreNav || (bar.first as PluginNav).inShell
      ? bar.first.branch
      : 0;

  void _setPanel(bool open) {
    if (open) closeOpenSheets();
    setState(() {
      _panelOpen = open;
      if (!open) _editing = false;
    });
  }

  void _open(NavEntry item) {
    _setPanel(false);
    final inBar = _shown(navLayout.value).bar.contains(item);
    // A plugin screen in the bar is a tab, unless it was installed since
    // the router was built
    if (inBar && (item is! PluginNav || item.inShell)) {
      if (_shell.currentIndex != item.branch) _shell.goBranch(item.branch);
      return;
    }
    if (item case PluginNav(:final path)) {
      context.push(path);
      return;
    }
    // From "Több" every page opens over the whole screen with a back header
    context.push(switch (item) {
      CoreNav(item: NavItem.messages) => '/messages',
      CoreNav(item: NavItem.account) => '/account',
      CoreNav(item: NavItem.settings) => '/settings',
      _ => '/more/${(item as CoreNav).item.name}',
    });
  }

  late final _drag = NavDragCallbacks(
    onStart: (_) {},
    onHover: (item, {required toBar, required index}) {
      final next = _shown(
        navLayout.value,
      ).move(item, toBar: toBar, index: index);
      if (next != null && next != _preview) setState(() => _preview = next);
    },
    onDrop: () {
      final preview = _preview;
      if (preview == null) return;
      saveNavLayout(preview);
      // A page taken out of the bar is no longer a tab, so the user goes
      // to the first one
      final current = _shell.currentIndex;
      if (!preview.bar.any((i) => i.branch == current && i is CoreNav)) {
        _shell.goBranch(_firstBranch(preview.bar));
      }
    },
    onEnd: () => setState(() => _preview = null),
  );

  @override
  Widget build(BuildContext context) {
    final data = initData;
    final bottomBg =
        appStyle.colors.backgroundGradient?.last ?? appStyle.colors.background;

    return PopScope(
      // Back closes the panel first
      canPop: !_panelOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setPanel(false);
      },
      child: ListenableBuilder(
        // A plugin enabled, disabled or installed changes what can be shown
        listenable: data.plugins,
        builder: (context, _) => ValueListenableBuilder(
          valueListenable: navLayout,
          builder: (context, saved, _) {
            final layout = _preview ?? _shown(saved);
            return Scaffold(
              backgroundColor: Colors.transparent,
              // The closed panel is only slid down, so it has to be cut off
              // here or it shows under the bar
              body: ClipRect(
                child: LayoutBuilder(
                  builder: (context, page) => Stack(
                    children: [
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color:
                                appStyle.colors.backgroundLinearGradient == null
                                ? appStyle.colors.background
                                : null,
                            gradient: appStyle.colors.backgroundLinearGradient,
                          ),
                          child: widget.child,
                        ),
                      ),
                      // The page dims behind the panel, a tap on it closes the panel
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: !_panelOpen,
                          child: AnimatedOpacity(
                            duration: navAnim,
                            opacity: _panelOpen ? 1 : 0,
                            child: GestureDetector(
                              onTap: () => _setPanel(false),
                              child: ColoredBox(color: appStyle.colors.a15p),
                            ),
                          ),
                        ),
                      ),
                      // The panel ends where the bar starts, so the bar stays
                      // visible below it
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: AnimatedSlide(
                          duration: _pulling
                              ? Duration.zero
                              : const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          offset: _panelOpen
                              ? Offset(0, _pull)
                              : const Offset(0, 1.1),
                          child: MorePanel(
                            key: _panelKey,
                            onPull: _onPull,
                            onPullEnd: _onPullEnd,
                            data: data,
                            layout: layout,
                            editing: _editing,
                            onToggleEdit: () =>
                                setState(() => _editing = !_editing),
                            onClose: () => _setPanel(false),
                            onOpen: _open,
                            drag: _drag,
                            pageHeight: page.maxHeight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // With the panel open the bar is the end of the page gradient
              // the panel runs into, so the two read as one sheet
              bottomNavigationBar: AnimatedContainer(
                duration: navAnim,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: _panelOpen
                        ? List.filled(3, bottomBg)
                        : [bottomBg, bottomBg, bottomBg.withValues(alpha: 0.0)],
                    stops: const [0.0, 0.66, 1.0],
                  ),
                ),
                width: MediaQuery.sizeOf(context).width,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: NavBarRow(
                      data: data,
                      layout: layout,
                      currentIndex: _shell.currentIndex,
                      panelOpen: _panelOpen,
                      editing: _editing,
                      onOpen: _open,
                      onMore: () => _setPanel(!_panelOpen),
                      // The developer menu has no tile, holding "Több" opens it
                      onMoreLongPress: isDeveloper()
                          ? () => context.push('/debug')
                          : null,
                      drag: _drag,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
