import 'package:firka/l10n/app_localizations.dart';
import 'package:firka/plugins/settings/permission_row.dart';
import 'package:firka/plugins/settings/permission_text.dart';
import 'package:firka/plugins/settings/sheet_frame.dart';
import 'package:firka/ui/phone/screens/settings/settings_toggle.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:flutter/material.dart';

Widget _header(String text) => Padding(
  padding: const EdgeInsets.only(top: 12),
  child: Text(
    text,
    style: appStyle.fonts.H_14px.apply(color: appStyle.colors.textPrimary),
  ),
);

Widget _note(String text) => Text(
  text,
  style: appStyle.fonts.B_14R.apply(color: appStyle.colors.textSecondary),
);

/// Asks the user to install [info]. Required permissions come with it, and so
/// do the optional ones that are not sensitive; the returned set is the optional
/// permissions the user agreed to, or null when the sheet was cancelled.
///
/// [initial] are optional sensitive permissions that start switched on, for
/// reviewing an update.
///
/// Built-in plugins never show this: they get everything without a prompt.
Future<Set<String>?> showInstallSheet(
  BuildContext context,
  PluginInfo info, {
  Set<String> initial = const {},
}) {
  final l10n = AppLocalizations.of(context)!;
  final optional = info.optional.toSet();
  final sensitive = info.optional.where(info.sensitive.contains).toList();
  final plain = optional.difference(info.sensitive.toSet());
  var on = {...initial.intersection(optional.toSet())};

  return showPluginSheet<Set<String>>(
    context,
    title: l10n.pl_install_title,
    children: [
      Text(
        info.name,
        style: appStyle.fonts.H_18px.apply(color: appStyle.colors.textPrimary),
      ),
      Text(
        '${l10n.pl_version(info.version)} · '
        '${pluginCategoryLabel(l10n, info.category)}',
        style: appStyle.fonts.B_14R.apply(color: appStyle.colors.textSecondary),
      ),
      if (info.description case final description?) Text(description),
      if (info.required_.isNotEmpty) ...[
        _header(l10n.pl_required),
        _note(l10n.pl_required_desc),
        for (final permission in info.required_)
          PermissionRow(
            permission: permission,
            trailing: Icon(
              Icons.lock_outline,
              size: 18,
              color: appStyle.colors.textTertiary,
            ),
          ),
      ],
      if (optional.isNotEmpty) ...[
        _header(l10n.pl_optional),
        if (sensitive.isNotEmpty) _note(l10n.pl_optional_desc),
        StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              for (final permission in sensitive)
                PermissionRow(
                  permission: permission,
                  trailing: SettingsToggle(
                    value: on.contains(permission),
                    onChanged: (v) => setState(() {
                      v ? on.add(permission) : on.remove(permission);
                    }),
                  ),
                ),
            ],
          ),
        ),
        for (final permission in plain) PermissionRow(permission: permission),
      ],
    ],
    footer: SheetButtons(
      confirmLabel: l10n.pl_install_button,
      result: () => {...on, ...plain},
    ),
  );
}
