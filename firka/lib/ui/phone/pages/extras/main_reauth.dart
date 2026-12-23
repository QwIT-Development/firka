import 'package:firka/app/app_state.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka/ui/phone/widgets/login_webview.dart';
import 'package:firka/ui/phone/widgets/password_login_form.dart';
import 'package:firka_common/ui/components/firka_bottom_sheet.dart';
import 'package:flutter/material.dart';

void showReauthBottomSheet(
  BuildContext context,
  AppInitialization data,
  String message,
) {
  data.toastCubit.clear();
  final client = data.client!;
  final webLogin = client.backend.webLogin;
  final platform = client.cache.token.toSession().platform;
  showFirkaModalSheet(
    context,
    enableDrag: false,
    builder: (BuildContext context) {
      final height = MediaQuery.of(context).size.height * 0.92;
      return SizedBox(
        height: height,
        child: Container(
          decoration: BoxDecoration(
            color: appStyle.colors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: appStyle.colors.errorCard,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: Text(
                  message,
                  style: appStyle.fonts.B_16R.copyWith(
                    color: appStyle.colors.errorText,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              Expanded(
                child: webLogin != null
                    ? LoginWebviewWidget(
                        data,
                        login: webLogin,
                        platform: platform,
                        username: client.cache.token.username,
                        institution: client.cache.token.iss,
                      )
                    : Padding(
                        padding: const EdgeInsets.all(16),
                        child: PasswordLoginForm(
                          data,
                          login: client.backend.passwordLogin!,
                          platform: platform,
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
