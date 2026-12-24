import "package:dart_jsonwebtoken/dart_jsonwebtoken.dart";
import "package:firka/core/demo_mode.dart";
import "package:firka/app/app_state.dart";
import "package:firka/app/initialization.dart";
import "package:firka/core/logout.dart";
import "package:firka/services/notification_delivery_service.dart";
import "package:firka/ui/phone/screens/settings/settings_metrics.dart";
import "package:firka/ui/shared/firka_icon.dart";
import "package:firka/ui/theme/style.dart";
import "package:firka/ui/phone/widgets/start_login.dart";
import "package:firka/plugins/settings/plugin_toggle.dart";
import "package:firka_common/ui/components/firka_popup.dart";
import "package:firka_common/data/models/token_model.dart";
import "package:firka_common/ui/components/firka_card.dart";
import "package:flutter/material.dart";
import "package:majesticons_flutter/majesticons_flutter.dart";

class SettingsAccountPickerView extends StatelessWidget {
  final AppInitialization data;
  final List<TokenModel> tokens;
  final void Function(VoidCallback fn) setStateOuter;

  const SettingsAccountPickerView({
    required this.data,
    required this.tokens,
    required this.setStateOuter,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: settingsItemGap,
      children: [
        // a plugin turned on or off disables or enables its accounts
        for (final token in tokens)
          ListenableBuilder(
            listenable: data.plugins,
            builder: (context, _) => _accountRow(context, token),
          ),
        GestureDetector(
          child: FirkaCard(
            height: 52,
            margin: EdgeInsets.zero,
            padding: settingsItemPadding,
            left: [
              Text(
                data.l10n.s_acc_add,
                style: appStyle.fonts.B_16R.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
            ],
          ),
          onTap: () => startLogin(context, data),
        ),
        // A section's gap (20) before logging out, the column spaces 10
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: GestureDetector(
            child: FirkaCard(
              height: 48,
              margin: EdgeInsets.zero,
              padding: settingsItemPadding,
              left: [
                FirkaIconWidget(
                  FirkaIconType.majesticons,
                  Majesticon.doorExitSolid,
                  size: 24,
                  color: appStyle.colors.accent,
                ),
                const SizedBox(width: 12),
                Text(
                  data.l10n.s_acc_logout,
                  style: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                ),
              ],
            ),
            onTap: () => _logout(context),
          ),
        ),
      ],
    );
  }

  /// The active account is a full card with a check, the others are dimmed
  Widget _accountRow(BuildContext context, TokenModel token) {
    final jwt = JWT.decode(token.idToken);
    final payload = jwt.payload as Map<String, dynamic>;
    String studentRole = payload["role"];
    if (studentRole == "Tanulo") {
      studentRole = "Tanuló";
    } else if (studentRole == "Gondviselo") {
      studentRole = "Gondviselő";
    }
    final active = token.key == data.settings.selectedAccountKey;
    final usable = data.usable(token);

    return GestureDetector(
      child: FirkaCard(
        height: 52,
        margin: EdgeInsets.zero,
        padding: settingsItemPadding,
        color: active ? null : appStyle.colors.card.withAlpha(128),
        left: [
          Text(
            shownName(payload["name"]),
            style: (active ? appStyle.fonts.B_16SB : appStyle.fonts.B_16R)
                .apply(
                  color: usable
                      ? appStyle.colors.textPrimary
                      : appStyle.colors.textTertiary,
                ),
          ),
          const SizedBox(width: 8),
          Text(
            studentRole,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textTertiary,
            ),
          ),
        ],
        right: [
          if (!usable)
            Text(
              data.l10n.acc_disabled,
              style: appStyle.fonts.B_14R.apply(
                color: appStyle.colors.textTertiary,
              ),
            )
          else if (active)
            FirkaIconWidget(
              FirkaIconType.majesticonsLocal,
              "check",
              size: 20,
              color: appStyle.colors.secondary,
            ),
        ],
      ),
      onTap: () => usable
          ? _switchAccount(context, token)
          : _explainDisabled(context, token),
    );
  }

  Future<void> _explainDisabled(BuildContext context, TokenModel token) async {
    final l10n = data.l10n;
    final plugin = data.plugins.providerOf(token.backendId);
    final open = await showFirkaPopup<bool>(
      context,
      icon: Majesticon.puzzleSolid,
      title: l10n.acc_disabled,
      subtitle: l10n.acc_disabled_body(plugin?.info.name ?? token.backendId),
      children: [
        Builder(
          builder: (context) => Column(
            spacing: 8,
            children: [
              popupButton(
                label: l10n.pl_open,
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
    if (open == true && context.mounted) await openPluginsPage(context);
  }

  Future<void> _switchAccount(BuildContext context, TokenModel token) async {
    if (token.key == data.settings.selectedAccountKey) {
      return;
    }

    await NotificationDeliveryService.onUserLogout();

    await data.settings.setSelectedAccountKey(token.key);
    await initializeApp();

    if (data.client != null) {
      await NotificationDeliveryService.onUserLogin(client: data.client!);
    }

    if (!context.mounted) return;
    final nav = Navigator.of(context);
    if (nav.canPop()) nav.pop();
    appRouter?.go('/home');
  }

  Future<void> _logout(BuildContext context) async {
    if (context.mounted) {
      final nav = Navigator.of(context);
      if (nav.canPop()) nav.pop();
    }
    await logOut(data);
  }
}
