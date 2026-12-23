import "dart:math" as math;

import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:flutter/material.dart';

/// The round accent badge at the top of a sheet or popup.
Widget popupIcon(Object icon) {
  return Container(
    width: 56,
    height: 56,
    decoration: BoxDecoration(
      color: appStyle.colors.accent.withValues(alpha: 0.25),
      shape: BoxShape.circle,
    ),
    child: Center(
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: appStyle.colors.accent,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: FirkaIconWidget(
            FirkaIconType.majesticons,
            icon,
            size: 20,
            color: appStyle.colors.textPrimaryLight,
          ),
        ),
      ),
    ),
  );
}

/// The small round-ended button of the design ("button/small"), the accent
/// one is the main action.
Widget pillButton(
  String label, {
  required bool primary,
  required VoidCallback onTap,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: primary
            ? appStyle.colors.accent
            : appStyle.colors.buttonSecondaryFill,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: appStyle.colors.shadowColor,
            offset: const Offset(0, 1),
            blurRadius: appStyle.colors.shadowBlur.toDouble(),
          ),
        ],
      ),
      child: Text(
        label,
        style: primary
            ? appStyle.fonts.B_14SB.apply(
                color: appStyle.colors.textPrimaryLight,
              )
            : appStyle.fonts.B_14R.apply(color: appStyle.colors.textSecondary),
      ),
    ),
  );
}

/// A full width button of a sheet or popup.
Widget popupButton({
  required String label,
  required Color color,
  required VoidCallback onTap,
}) {
  return SizedBox(
    width: double.infinity,
    child: GestureDetector(
      onTap: onTap,
      child: FirkaCard(
        color: color,
        left: const [],
        center: [
          Text(
            label,
            style: appStyle.fonts.B_16SB.apply(color: _textOn(color)),
          ),
        ],
      ),
    ),
  );
}

/// The theme's dark or light text, whichever reads better on [fill]. A dark
/// theme's light text vanishes on a light accent button otherwise.
Color _textOn(Color fill) {
  final colors = appStyle.colors;
  double contrast(Color text) {
    final a = fill.computeLuminance(), b = text.computeLuminance();
    return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
  }

  return contrast(colors.textPrimary) >= contrast(colors.textPrimaryLight)
      ? colors.textPrimary
      : colors.textPrimaryLight;
}

/// A card in the middle of the screen. Unlike a bottom sheet it moves up
/// with the keyboard, so a text field in it stays visible.
Future<T?> showFirkaPopup<T>(
  BuildContext context, {
  required Object icon,
  required String title,
  String? subtitle,
  required List<Widget> children,
}) {
  return showDialog<T>(
    context: context,
    barrierColor: appStyle.colors.a15p,
    builder: (context) => Dialog(
      backgroundColor: appStyle.colors.background,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              popupIcon(icon),
              const SizedBox(height: 16),
              Text(
                headingText(title),
                textAlign: TextAlign.center,
                style: appStyle.fonts.H_H2.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: appStyle.fonts.B_16R.apply(
                    color: appStyle.colors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ...children,
            ],
          ),
        ),
      ),
    ),
  );
}

/// The result of [showInputPopup]: the text saved, or [reset] when the user
/// asked for the original back.
class InputPopupResult {
  final String? value;
  final bool reset;

  const InputPopupResult.save(String this.value) : reset = false;
  const InputPopupResult.reset() : value = null, reset = true;
}

/// A text field in a popup, filled with [initialValue]. Null when cancelled.
Future<InputPopupResult?> showInputPopup(
  BuildContext context, {
  required Object icon,
  required String title,
  String? subtitle,
  required String initialValue,
  required String saveLabel,
  String? resetLabel,
  required String cancelLabel,
}) {
  final controller = TextEditingController(text: initialValue);

  void save(BuildContext context) {
    final value = controller.text.trim();
    if (value.isEmpty) return;
    Navigator.of(context).pop(InputPopupResult.save(value));
  }

  return showFirkaPopup<InputPopupResult>(
    context,
    icon: icon,
    title: title,
    subtitle: subtitle,
    children: [
      Builder(
        builder: (context) => Column(
          spacing: 8,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: appStyle.colors.card,
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: controller,
                autofocus: true,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => save(context),
                cursorColor: appStyle.colors.accent,
                style: appStyle.fonts.B_16R.apply(
                  color: appStyle.colors.textPrimary,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            popupButton(
              label: saveLabel,
              color: appStyle.colors.accent,
              onTap: () => save(context),
            ),
            if (resetLabel != null)
              popupButton(
                label: resetLabel,
                color: appStyle.colors.buttonSecondaryFill,
                onTap: () =>
                    Navigator.of(context).pop(const InputPopupResult.reset()),
              ),
            popupButton(
              label: cancelLabel,
              color: appStyle.colors.buttonSecondaryFill,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ],
  );
}
