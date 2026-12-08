import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:firka/app/app_state.dart';
import 'package:firka/core/profile_picture.dart';
import 'package:firka/ui/components/firka_popup.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:flutter/material.dart';

/// Moving and zooming a picked photo under the round avatar frame. Pops with
/// the cropped picture, or null on cancel.
class ProfileCropScreen extends StatefulWidget {
  final AppInitialization data;
  final Uint8List photo;

  const ProfileCropScreen({required this.data, required this.photo, super.key});

  @override
  State<ProfileCropScreen> createState() => _ProfileCropScreenState();
}

class _ProfileCropScreenState extends State<ProfileCropScreen> {
  static const _maxZoom = 6.0;

  ui.Image? _image;
  var _side = 0.0;
  var _zoom = 1.0;

  /// Where the photo's top left corner is, from the frame's top left
  var _offset = Offset.zero;

  var _startZoom = 1.0;
  var _startFocal = Offset.zero;
  var _startOffset = Offset.zero;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    ui.decodeImageFromList(widget.photo, (image) {
      if (mounted) {
        setState(() => _image = image);
      } else {
        image.dispose();
      }
    });
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  /// Photo pixels per frame pixel at zoom 1: the short side fills the frame
  double get _fit => _side / min(_image!.width, _image!.height);

  Size get _shown =>
      Size(_image!.width * _fit * _zoom, _image!.height * _fit * _zoom);

  /// The photo always covers the whole frame
  Offset _clamp(Offset offset) {
    final shown = _shown;
    return Offset(
      offset.dx.clamp(_side - shown.width, 0.0),
      offset.dy.clamp(_side - shown.height, 0.0),
    );
  }

  void _layout(double side) {
    if (side == _side) return;
    _side = side;
    final shown = _shown;
    _offset = Offset((side - shown.width) / 2, (side - shown.height) / 2);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final scale = _fit * _zoom;
    final crop = Rect.fromLTWH(
      -_offset.dx / scale,
      -_offset.dy / scale,
      _side / scale,
      _side / scale,
    );
    final bytes = await cropProfilePicture(widget.photo, crop);
    if (mounted) Navigator.of(context).pop(bytes);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    final image = _image;

    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                headingText(l10n.s_profile_crop),
                style: appStyle.fonts.H_H2.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
              Expanded(
                child: Center(
                  child: image == null
                      ? CircularProgressIndicator(color: appStyle.colors.accent)
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            _layout(
                              min(constraints.maxWidth, constraints.maxHeight),
                            );
                            return _frame(image);
                          },
                        ),
                ),
              ),
              Row(
                children: [
                  pillButton(
                    l10n.cancel,
                    primary: false,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  pillButton(l10n.save, primary: true, onTap: _save),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _frame(ui.Image image) {
    final shown = _shown;
    return GestureDetector(
      onScaleStart: (d) {
        _startZoom = _zoom;
        _startFocal = d.localFocalPoint;
        _startOffset = _offset;
      },
      onScaleUpdate: (d) {
        setState(() {
          _zoom = (_startZoom * d.scale).clamp(1.0, _maxZoom);
          // The photo point under the fingers stays under them
          final point = (_startFocal - _startOffset) / _startZoom;
          _offset = _clamp(d.localFocalPoint - point * _zoom);
        });
      },
      child: SizedBox.square(
        dimension: _side,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: _offset.dx,
              top: _offset.dy,
              width: shown.width,
              height: shown.height,
              child: RawImage(
                image: image,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _CircleMaskPainter(
                    shade: appStyle.colors.background.withValues(alpha: 0.7),
                    ring: appStyle.colors.accent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dims the photo outside the circle that becomes the avatar.
class _CircleMaskPainter extends CustomPainter {
  final Color shade;
  final Color ring;

  const _CircleMaskPainter({required this.shade, required this.ring});

  @override
  void paint(Canvas canvas, Size size) {
    final circle = Rect.fromLTWH(0, 0, size.width, size.height);
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(circle)
      ..addOval(circle);
    canvas.drawPath(mask, Paint()..color = shade);
    canvas.drawOval(
      circle.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ring,
    );
  }

  @override
  bool shouldRepaint(_CircleMaskPainter old) =>
      old.shade != shade || old.ring != ring;
}
