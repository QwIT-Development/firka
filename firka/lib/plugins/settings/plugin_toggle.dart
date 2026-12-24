import 'package:firka/app/app_state.dart';
import 'package:firka/app/initialization.dart';
import 'package:firka/l10n/app_localizations.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka/plugins/settings/plugins_page.dart';
import 'package:firka/services/notification_delivery_service.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:firka_common/ui/components/firka_popup.dart';
import 'package:flutter/material.dart';
import 'package:isar_community/isar.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

/// Settings → Plugins, also from the login screen, where there are no settings
Future<void> openPluginsPage(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const PluginsPage()));

/// Turns a plugin on or off from the UI. The accounts of a school system
/// plugin are disabled while it is off, so turning one off asks first. The
/// app then moves to an account that still works, or to the login screen.
Future<void> setPluginEnabled(
  BuildContext context,
  LoadedPlugin plugin,
  bool enabled,
) async {
  final backendId = plugin.info.backend?.id;
  final accounts = backendId == null
      ? 0
      : await initData.isar.tokenModels
            .filter()
            .backendIdEqualTo(backendId)
            .count();
  if (!enabled && accounts > 0) {
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showFirkaPopup<bool>(
      context,
      icon: Majesticon.alertCircleSolid,
      title: l10n.pl_off_title(plugin.info.name),
      subtitle: l10n.pl_off_body(accounts),
      children: [
        Builder(
          builder: (context) => Column(
            spacing: 8,
            children: [
              popupButton(
                label: l10n.pl_off,
                color: appStyle.colors.accent,
                onTap: () => Navigator.of(context).pop(true),
              ),
              popupButton(
                label: l10n.cancel,
                color: appStyle.colors.buttonSecondaryFill,
                onTap: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ],
    );
    if (confirmed != true) return;
  }

  await initData.plugins.setEnabled(plugin.id, enabled);
  if (accounts > 0) await _followAccounts();
}

/// Reloads the active account, which may have moved to another one
Future<void> _followAccounts() async {
  final before = initData.client?.cache.token.key;
  await initializeApp();
  final client = initData.client;
  final after = client?.cache.token.key;
  if (before == after) return;

  if (before != null) await NotificationDeliveryService.onUserLogout();
  if (client != null) {
    await NotificationDeliveryService.onUserLogin(client: client);
  }
  appRouter?.go(client == null ? '/login' : '/home');
}
