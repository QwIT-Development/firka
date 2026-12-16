import 'package:firka/ui/shared/dave_mascot.dart';
import 'package:flutter/material.dart';

/// Pull to refresh with Dave in place of the spinner: he drops in while the
/// list is pulled and keeps animating until the refresh is done.
class DaveRefresh extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final ScrollNotificationPredicate notificationPredicate;
  final RefreshIndicatorTriggerMode triggerMode;
  final Widget child;

  const DaveRefresh({
    required this.onRefresh,
    required this.child,
    this.notificationPredicate = defaultScrollNotificationPredicate,
    this.triggerMode = RefreshIndicatorTriggerMode.onEdge,
    super.key,
  });

  @override
  State<DaveRefresh> createState() => _DaveRefreshState();
}

class _DaveRefreshState extends State<DaveRefresh> {
  RefreshIndicatorStatus? _status;

  @override
  Widget build(BuildContext context) {
    // only once the pull is far enough to refresh, not on a light pull or
    // an upward scroll that starts at the top
    final shown = switch (_status) {
      RefreshIndicatorStatus.armed ||
      RefreshIndicatorStatus.snap ||
      RefreshIndicatorStatus.refresh => 1.0,
      _ => 0.0,
    };

    return Stack(
      children: [
        RefreshIndicator.noSpinner(
          onRefresh: widget.onRefresh,
          onStatusChange: (status) => setState(() => _status = status),
          notificationPredicate: widget.notificationPredicate,
          triggerMode: widget.triggerMode,
          child: widget.child,
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: AnimatedSlide(
              offset: Offset(0, shown - 1),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: shown > 0 ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                // a hidden Dave would keep his animation timer running and
                // ask for a new frame five times a second on every page
                child: _status == null
                    ? const SizedBox(height: 60)
                    : const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Center(child: DaveLoading(size: 48)),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
