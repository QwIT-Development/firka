import 'package:firka_common/ui/theme/style.dart';
import 'package:flutter/material.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Live camera preview that reports the first non-empty QR value of each
/// detection. Fills its parent, so the caller sets the size and rounding.
class QrScannerView extends StatefulWidget {
  final ValueChanged<String> onScanned;

  /// Shown when the camera cannot start
  final String unavailableTitle;

  /// Shown under [unavailableTitle], pointing at another way in
  final String? unavailableHint;

  const QrScannerView({
    required this.onScanned,
    required this.unavailableTitle,
    this.unavailableHint,
    super.key,
  });

  @override
  State<QrScannerView> createState() => _QrScannerViewState();
}

class _QrScannerViewState extends State<QrScannerView> {
  // MobileScanner's own autoStart awaits a stop in debug builds and then
  // starts without checking whether the controller was disposed meanwhile,
  // which throws when the view only lives for a frame (the import sheet
  // swapping to its preview). Starting here lets that case be ignored.
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    autoStart: false,
  );

  /// Set once the camera fails, so the scan frame and torch button (which
  /// overlay the error message otherwise) are hidden.
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.start().catchError((Object e) {
        // errorBuilder already shows the failure (denied permission etc.)
        if (e is MobileScannerException) return;
        throw e;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: (capture) {
            for (final barcode in capture.barcodes) {
              final raw = barcode.rawValue;
              if (raw != null && raw.isNotEmpty) {
                widget.onScanned(raw);
                break;
              }
            }
          },
          errorBuilder: (context, error) {
            if (!_hasError) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _hasError = true);
              });
            }
            return Container(
              color: appStyle.colors.card,
              padding: const EdgeInsets.all(16),
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Majesticon(
                        Majesticon.cameraOffLine,
                        color: appStyle.colors.textSecondary,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.unavailableTitle,
                        textAlign: TextAlign.center,
                        style: appStyle.fonts.B_14SB.apply(
                          color: appStyle.colors.textPrimary,
                        ),
                      ),
                      if (widget.unavailableHint != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          widget.unavailableHint!,
                          textAlign: TextAlign.center,
                          style: appStyle.fonts.B_12R.apply(
                            color: appStyle.colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        if (!_hasError) ...[
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              border: Border.all(
                color: appStyle.colors.accent.withValues(alpha: 0.8),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: Majesticon(
                Majesticon.lightningBoltSolid,
                color: Colors.white,
                size: 18,
              ),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.45),
              ),
              onPressed: () => _controller.toggleTorch(),
            ),
          ),
        ],
      ],
    );
  }
}
