import 'package:flutter/material.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka_common/core/state/firka_state.dart';
import 'package:firka/ui/phone/screens/settings/settings_metrics.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_card.dart';

class WelcomeMessageScreen extends StatefulWidget {
  final AppInitialization data;

  const WelcomeMessageScreen(this.data, {super.key});

  @override
  State<WelcomeMessageScreen> createState() => _WelcomeMessageScreenState();
}

class _WelcomeMessageScreenState extends FirkaState<WelcomeMessageScreen> {
  late final _title = TextEditingController(text: Settings.welcomeTitle.value);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    final scale = settingsScale(context);

    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BackHeader(l10n.s_extras),
              const SizedBox(height: 16),
              Text(
                l10n.s_welcome_msg,
                style: appStyle.fonts.H_H1.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              FirkaCard(
                rounding: settingsItemRounding * scale,
                padding: settingsItemPadding,
                margin: settingsItemMargin,
                left: [
                  Expanded(
                    child: TextField(
                      controller: _title,
                      onChanged: (value) =>
                          Settings.welcomeTitle.set(value.trim()),
                      cursorColor: appStyle.colors.accent,
                      style: appStyle.fonts.B_16SB.apply(
                        color: appStyle.colors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: l10n.good_morning('{name}'),
                        hintStyle: appStyle.fonts.B_16R.apply(
                          color: appStyle.colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
