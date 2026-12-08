import 'package:firka/app/app_state.dart';
import 'package:firka/ui/phone/pages/extras/main_error.dart';
import 'package:firka_common/core/bloc/toast_cubit.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka/ui/phone/pages/extras/main_reauth.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:flutter/material.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

Widget? buildToastWidget(BuildContext context, ToastState state) {
  switch (state.type) {
    case .fetching:
      return FirkaToastWidget.fetching(context);
    case .error:
      return FirkaToastWidget.error(context, state.extra!);
    case .reauth:
      return FirkaToastWidget.reauth(context);
    case .none:
      return null;
  }
}

class FirkaToastWidget extends StatefulWidget {
  final Function()? onTap;
  final Function()? onDismiss;
  final List<Widget> children;
  final Color backgroundColor;
  final Color? borderColor;

  const FirkaToastWidget({
    super.key,
    required this.backgroundColor,
    this.borderColor,
    this.onTap,
    this.onDismiss,
    required this.children,
  });

  factory FirkaToastWidget.fetching(BuildContext context) {
    return FirkaToastWidget(
      backgroundColor: appStyle.colors.card,
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(color: appStyle.colors.accent),
        ),
        SizedBox(width: 8),
        Text(
          initData.l10n.refreshing,
          style: appStyle.fonts.B_16SB.copyWith(
            color: appStyle.colors.textPrimary,
          ),
        ),
      ],
    );
  }

  factory FirkaToastWidget.error(BuildContext context, Object e) {
    return FirkaToastWidget(
      backgroundColor: appStyle.colors.errorCard,
      onDismiss: () {
        initData.toastCubit.clear();
      },
      children: [
        Text(
          initData.l10n.api_error,
          style: appStyle.fonts.B_16SB.copyWith(
            color: appStyle.colors.errorText,
          ),
        ),
        SizedBox(width: 8),
        GestureDetector(
          child: FirkaIconWidget(
            FirkaIconType.majesticons,
            Majesticon.questionCircleSolid,
            color: appStyle.colors.errorAccent,
            size: 20,
          ),
          onTap: () {
            showErrorBottomSheet(
              context,
              "$e\n${e is Error ? e.stackTrace ?? '' : ''}",
            );
          },
        ),
      ],
    );
  }

  factory FirkaToastWidget.reauth(BuildContext context) {
    return FirkaToastWidget(
      backgroundColor: appStyle.colors.errorCard,
      onTap: () {
        initData.toastCubit.clear();
        showReauthBottomSheet(context, initData, initData.l10n.reauth);
      },
      onDismiss: () {
        initData.toastCubit.clear();
      },
      children: [
        Text(
          initData.l10n.reauth,
          style: appStyle.fonts.B_16SB.copyWith(
            color: appStyle.colors.errorText,
          ),
        ),
        SizedBox(width: 8),
        FirkaIconWidget(
          FirkaIconType.majesticons,
          Majesticon.loginSolid,
          color: appStyle.colors.errorAccent,
          size: 24,
        ),
      ],
    );
  }

  @override
  State<FirkaToastWidget> createState() => _FirkaToastWidgetState();
}

class _FirkaToastWidgetState extends State<FirkaToastWidget> {
  double _dragOffset = 0;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).size.height / 1.6 + _dragOffset,
      left: 0.0,
      right: 0.0,
      bottom: 0,
      child: Center(
        child: GestureDetector(
          onTap: widget.onTap,
          onVerticalDragUpdate: (details) {
            setState(() {
              if (widget.onDismiss != null) _dragOffset += details.delta.dy;
              if (_dragOffset < 0) _dragOffset = 0;
            });
          },
          onVerticalDragEnd: (details) {
            if (_dragOffset > 50) {
              widget.onDismiss!();
            } else {
              setState(() {
                _dragOffset = 0;
              });
            }
          },
          child: Card(
            // Long notes wrap inside the screen instead of running off it
            margin: const EdgeInsets.symmetric(horizontal: 20),
            color: widget.backgroundColor,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(20)),
              side: widget.borderColor == null
                  ? BorderSide.none
                  : BorderSide(color: widget.borderColor!),
            ),
            child: Padding(
              padding: EdgeInsets.all(10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: widget.children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A short note over whatever page is open, for places outside the home
/// screen that has the toast cubit's own host
void showInfoToast(BuildContext context, String text) {
  final overlay = Overlay.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => FirkaToastWidget(
      backgroundColor: appStyle.colors.card,
      borderColor: appStyle.colors.accent,
      onTap: () => entry.remove(),
      children: [
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: appStyle.fonts.B_16SB.copyWith(
              color: appStyle.colors.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );
  overlay.insert(entry);
  // Long enough to read: a second and a half plus a bit per word
  final words = text.split(' ').length;
  final shown = Duration(milliseconds: (1500 + words * 350).clamp(2500, 7000));
  Future.delayed(shown, () {
    if (entry.mounted) entry.remove();
  });
}
