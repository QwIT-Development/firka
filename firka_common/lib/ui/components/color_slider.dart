import "package:flutter/material.dart";

class ColorSlider extends StatelessWidget {
  final double value;
  final LinearGradient trackGradient;
  final Color thumbColor;
  final ValueChanged<double> onChanged;

  const ColorSlider({
    required this.value,
    required this.trackGradient,
    required this.thumbColor,
    required this.onChanged,
    super.key,
  });

  static const _trackHeight = 32.0;
  static const _thumbSize = 28.0;
  static const _thumbRadius = _thumbSize / 2;
  static const _edgePad = 2.0;

  void _setFromLocalX(double localX, double width) {
    final start = _edgePad + _thumbRadius;
    final end = width - _edgePad - _thumbRadius;
    if (end <= start) return;
    final t = ((localX - start) / (end - start)).clamp(0.0, 1.0);
    onChanged(t);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: _trackHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_trackHeight / 2),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final start = _edgePad + _thumbRadius;
            final end = width - _edgePad - _thumbRadius;
            final thumbLeft = start + value * (end - start) - _thumbRadius;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _setFromLocalX(d.localPosition.dx, width),
              onHorizontalDragUpdate: (d) =>
                  _setFromLocalX(d.localPosition.dx, width),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(decoration: BoxDecoration(gradient: trackGradient)),
                  Positioned(
                    left: thumbLeft,
                    top: (_trackHeight - _thumbSize) / 2,
                    child: Container(
                      width: _thumbSize,
                      height: _thumbSize,
                      alignment: Alignment.center,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: thumbColor,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1A000000),
                              offset: Offset(0, 1),
                              blurRadius: 3.7,
                            ),
                            BoxShadow(
                              color: Color(0x1A000000),
                              offset: Offset(0, 5),
                              blurRadius: 9.6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
