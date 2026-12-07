import 'dart:math';

import 'package:flutter/material.dart';

class CircularProgressIndicatorWidget extends StatefulWidget {
  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  const CircularProgressIndicatorWidget({
    super.key,
    required this.progress,
    this.strokeWidth = 8.0,
    required this.color,
    required this.trackColor,
  });

  @override
  CircularProgressIndicatorWidgetState createState() =>
      CircularProgressIndicatorWidgetState();
}

class CircularProgressIndicatorWidgetState
    extends State<CircularProgressIndicatorWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _animation = Tween<double>(
      begin: 0.0,
      end: widget.progress,
    ).animate(_controller);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          painter: CircularProgressPainter(
            progress: _animation.value,
            strokeWidth: widget.strokeWidth,
            color: widget.color,
            trackColor: widget.trackColor,
          ),
          child: SizedBox.expand(), // Fill the entire screen
        );
      },
    );
  }
}

/// Ring along the edge of a round screen, open at the top where the lesson
/// number sits. [progress] fills it clockwise from the right side of the gap.
class CircularProgressPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  CircularProgressPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  static const _startAngle = -pi / 3;
  static const _maxSweep = 5 * pi / 3;
  static const _inset = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - _inset - strokeWidth / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      _startAngle,
      _maxSweep,
      false,
      paint..color = trackColor,
    );
    canvas.drawArc(
      rect,
      _startAngle,
      _maxSweep * progress.clamp(0.0, 1.0),
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}
