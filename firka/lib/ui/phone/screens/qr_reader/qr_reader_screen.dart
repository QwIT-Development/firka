import 'dart:async';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/ui/phone/screens/themes/user_theme.dart';
import 'package:firka/ui/phone/widgets/qr_scanner_view.dart';
import 'package:firka/ui/shared/back_header.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class QrReaderScreen extends StatefulWidget {
  final AppInitialization data;

  const QrReaderScreen(this.data, {super.key});

  @override
  State<QrReaderScreen> createState() => _QrReaderScreenState();
}

class _QrReaderScreenState extends FirkaState<QrReaderScreen> {
  bool _invalid = false;
  bool _done = false;
  Timer? _invalidTimer;

  @override
  void dispose() {
    _invalidTimer?.cancel();
    super.dispose();
  }

  void _onScanned(String raw) {
    if (_done) return;
    if (raw.trim().tryDecodeThemeData() == null) {
      if (!_invalid) setState(() => _invalid = true);
      _invalidTimer?.cancel();
      _invalidTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _invalid = false);
      });
      return;
    }
    _done = true;
    HapticFeedback.mediumImpact();
    // the themes screen opens its import sheet with this link already read in
    context.pushReplacement('/themes', extra: raw.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;

    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 20),
          child: Column(
            children: [
              BackHeader(l10n.s_qr_reader),
              const SizedBox(height: 20),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: QrScannerView(
                    onScanned: _onScanned,
                    unavailableTitle: l10n.qr_reader_camera_unavailable,
                    unavailableHint: l10n.qr_reader_use_other_option,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _invalid ? l10n.qr_reader_invalid : l10n.qr_reader_hint,
                textAlign: TextAlign.center,
                style: appStyle.fonts.B_14R.apply(
                  color: _invalid
                      ? appStyle.colors.errorAccent
                      : appStyle.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
