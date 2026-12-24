import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/ui/phone/widgets/login_webview.dart';
import 'package:firka/ui/phone/widgets/password_login_form.dart';
import 'package:firka/ui/phone/widgets/platform_picker.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_bottom_sheet.dart';
import 'package:flutter/material.dart';

/// Asks for the school system, then logs in to it. Used by the login screen
/// and by adding an account. Mock mode logs in with a password, because the
/// mock server has no login page.
Future<void> startLogin(BuildContext context, AppInitialization data) async {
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
