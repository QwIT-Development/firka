import 'package:firka_common/data/isar_writes.dart';
import 'package:firka/core/settings/settings_repository.dart';
import "package:dart_jsonwebtoken/dart_jsonwebtoken.dart";
import "package:firka/app/app_state.dart";
import "package:firka/app/initialization.dart";
import "package:firka/services/notification_delivery_service.dart";
import "package:firka/ui/phone/screens/settings/settings_metrics.dart";
import "package:firka_common/ui/shared/firka_icon.dart";
import "package:firka_common/ui/theme/style.dart";
import "package:firka/ui/phone/widgets/login_webview.dart";
import "package:kreta_student/data/models/token_model.dart";
import "package:firka_common/ui/components/firka_card.dart";
import "package:flutter/material.dart";
import "package:majesticons_flutter/majesticons_flutter.dart";
import "package:isar_community/isar.dart";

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
        for (final token in tokens) _accountRow(context, token),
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
          onTap: () {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              enableDrag: false,
              builder: (BuildContext context) {
                return LoginWebviewWidget(data);
              },
            );
          },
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

    return GestureDetector(
      child: FirkaCard(
        height: 52,
        margin: EdgeInsets.zero,
        padding: settingsItemPadding,
        color: active ? null : appStyle.colors.card.withAlpha(128),
        left: [
          Text(
            payload["name"],
            style: (active ? appStyle.fonts.B_16SB : appStyle.fonts.B_16R)
                .apply(color: appStyle.colors.textPrimary),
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
          if (active)
            FirkaIconWidget(
              FirkaIconType.majesticonsLocal,
              "check",
              size: 20,
              color: appStyle.colors.secondary,
            ),
        ],
      ),
      onTap: () => _switchAccount(context, token),
    );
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
    try {
      await NotificationDeliveryService.onUserLogout();

      final active = data.client!.cache.token.key;

      try {
        await data.client!.cache.clearAccountData();
      } catch (e) {
        logger.warning('[Settings] Failed to clear cached data on logout: $e');
      }

      await isarWrite(
        () => data.isar.writeTxn(() => data.isar.tokenModels.delete(active)),
      );
      await data.settings.setSelectedAccountKey(0);

      final accounts = await data.isar.tokenModels.where().findAll();

      await initializeApp();

      if (context.mounted) {
        final nav = Navigator.of(context);
        if (nav.canPop()) nav.pop();
      }
      if (accounts.isEmpty) {
        appRouter?.go('/login');
      } else {
        appRouter?.go('/home');
      }
    } catch (e, st) {
      logger.shout('[Settings] Logout failed: $e', e, st);
      if (context.mounted) {
        final nav = Navigator.of(context);
        if (nav.canPop()) nav.pop();
      }
      appRouter?.go('/login');
    }
  }
}
