import 'package:firka/l10n/app_localizations.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:flutter/material.dart';

import 'permission_text.dart';

/// A permission with its explanation, and a switch on the right when the
/// user can change it
class PermissionRow extends StatelessWidget {
  final String permission;
  final Widget? trailing;

  const PermissionRow({required this.permission, this.trailing, super.key});

  @override
  Widget build(BuildContext context) {
    final (title, description) = permissionText(
      AppLocalizations.of(context)!,
      permission,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  title,
                  style: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                ),
                Text(
                  description,
                  style: appStyle.fonts.B_14R.apply(
                    color: appStyle.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
