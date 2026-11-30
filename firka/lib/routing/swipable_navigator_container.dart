import 'package:firka/routing/chart_interaction_scope.dart';
import 'package:firka/routing/nav_layout.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class SwipableNavigatorContainer extends StatefulWidget {
  const SwipableNavigatorContainer({
    super.key,
    required this.navigationShell,
    required this.children,
  });

  final StatefulNavigationShell navigationShell;
  final List<Widget> children;

  @override
  State<SwipableNavigatorContainer> createState() =>
      _SwipableNavigatorContainerState();
}

class _SwipableNavigatorContainerState
    extends State<SwipableNavigatorContainer> {
  late PageController _pageController;
  bool _isAnimating = false;
  bool _isFirstBuild = true;

  /// Branches in the order of the bottom bar, swiping goes through these.
  /// A page opened from "Több" is added at the end while it is open.
  late List<int> _order = _readOrder();

  int get _currentPage => _order.indexOf(widget.navigationShell.currentIndex);

  List<int> _readOrder() {
    final order = [for (final item in navLayout.value.bar) item.branch];
    final current = widget.navigationShell.currentIndex;
    if (!order.contains(current)) order.add(current);
    return order;
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentPage);
    navLayout.addListener(_onLayoutChanged);
  }

  void _onLayoutChanged() {
    final order = _readOrder();
    if (listEquals(order, _order)) return;
    setState(() => _order = order);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(_currentPage);
      }
    });
  }

  @override
  void didUpdateWidget(SwipableNavigatorContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigationShell.currentIndex !=
        widget.navigationShell.currentIndex) {
      final order = _readOrder();
      if (!listEquals(order, _order)) {
        // A page from "Több" came or went, jump instead of sliding past
        // the pages in between
        _order = order;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pageController.hasClients) {
            _pageController.jumpToPage(_currentPage);
          }
        });
        return;
      }
      _syncToShellIndex();
    }
  }

  void _syncToShellIndex() {
    if (_isFirstBuild) {
      _isFirstBuild = false;
      if (_pageController.hasClients &&
          _pageController.page?.round() != _currentPage) {
        _pageController.jumpToPage(_currentPage);
      }
      return;
    }
    if (!_pageController.hasClients) return;
    if (_pageController.page?.round() == _currentPage) {
      return;
    }
    _isAnimating = true;
    _pageController
        .animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 175),
          curve: Curves.easeInOut,
        )
        .then((_) {
          if (mounted) _isAnimating = false;
        });
  }

  void _onPageChanged(int index) {
    if (_isAnimating) return;
    final branch = _order[index];
    if (branch != widget.navigationShell.currentIndex) {
      HapticFeedback.heavyImpact();
      widget.navigationShell.goBranch(branch);
    }
  }

  @override
  void dispose() {
    navLayout.removeListener(_onLayoutChanged);
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isChartInteracting = ChartInteractionScope.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: isChartInteracting,
      builder: (context, interacting, _) {
        return PageView(
          controller: _pageController,
          physics: interacting
              ? const NeverScrollableScrollPhysics()
              : const ClampingScrollPhysics(),
          onPageChanged: _onPageChanged,
          children: [for (final branch in _order) widget.children[branch]],
        );
      },
    );
  }
}
