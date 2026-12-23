import 'package:firka/app/app_state.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka/l10n/app_localizations.dart';
import 'package:firka/plugins/settings/permission_row.dart';
import 'package:firka/plugins/settings/sheet_frame.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:flutter/material.dart';

/// Answers a plugin's `permissions.request`. A permission it does not declare
/// is refused without asking; granting is also stored, so it survives a restart.
Future<bool> showPermissionRequestSheet(
  BuildContext context,
  LoadedPlugin plugin,
  String permission,
) async {
  final info = plugin.info;
  if (!info.optional.contains(permission)) return false;
  if (plugin.state.grants.contains(permission)) return true;

  final l10n = AppLocalizations.of(context)!;
  final allowed = await showPluginSheet<bool>(
    context,
    title: l10n.pl_request_title(info.name),
    children: [PermissionRow(permission: permission)],
    footer: Row(
      spacing: 12,
      children: [
        SheetButton(
          label: l10n.pl_deny,
          fill: appStyle.colors.card,
          textStyle: appStyle.fonts.B_16SB.apply(
            color: appStyle.colors.textPrimary,
          ),
          onTap: () => Navigator.pop(context, false),
        ),
        SheetButton(
          label: l10n.pl_allow,
          fill: appStyle.colors.accent,
          textStyle: appStyle.fonts.B_16SB.apply(
            color: appStyle.colors.buttonSecondaryFill,
          ),
          onTap: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  if (allowed != true) return false;

  await initData.plugins.setGranted(plugin.id, permission, true);
  return true;
}
