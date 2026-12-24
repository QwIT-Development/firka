import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/ui/phone/widgets/login_webview.dart';
import 'package:firka/ui/phone/widgets/password_login_form.dart';
import 'package:firka/ui/phone/widgets/platform_picker.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka/plugins/settings/plugin_toggle.dart';
import 'package:firka_common/ui/components/firka_bottom_sheet.dart';
import 'package:firka_common/ui/components/firka_popup.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:flutter/material.dart';

/// Asks for the school system, then logs in to it. Used by the login screen
/// and by adding an account. Mock mode logs in with a password, because the
/// mock server has no login page.
Future<void> startLogin(BuildContext context, AppInitialization data) async {
  if (data.backends.all.isEmpty) return _noPlatform(context, data);
  final leaf = await showPlatformPicker(
    context,
    data.backends,
    title: data.l10n.login_platform_title,
  );
  if (leaf == null || !context.mounted) return;
  final backend = data.backends.forPlatform(leaf.id);
  final passwordLogin = backend.passwordLogin;
  final webLogin = backend.webLogin;

  if (passwordLogin != null &&
      (Settings.mockBackendEnabled.value || webLogin == null)) {
    await showFirkaModalSheet<void>(
      context,
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SafeArea(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: appStyle.colors.background,
                borderRadius: BorderRadius.circular(16),
              ),
              child: PasswordLoginForm(
                data,
                login: passwordLogin,
                platform: leaf.id,
              ),
            ),
          ),
        );
      },
    );
    return;
  }

  if (webLogin == null) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    enableDrag: false,
    builder: (BuildContext context) {
      return LoginWebviewWidget(data, login: webLogin, platform: leaf.id);
    },
  );
}

/// Every school system plugin is off, so there is nothing to log in to
Future<void> _noPlatform(BuildContext context, AppInitialization data) async {
  final l10n = data.l10n;
  final open = await showFirkaPopup<bool>(
    context,
    icon: Majesticon.puzzleSolid,
    title: l10n.login_no_platform,
    subtitle: l10n.login_no_platform_body,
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
