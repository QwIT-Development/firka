import 'dart:async';

import 'package:firka/app/app_state.dart';
import 'package:firka/plugins/ui/plugin_view.dart';
import 'package:firka_common/ui/components/firka_bottom_sheet.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_common/ui/components/firka_popup.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:firka/ui/phone/pages/extras/firka_toast.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:flutter/material.dart';

/// A surface a plugin asked the app to invalidate
typedef PluginInvalidation = ({String plugin, String surface});

/// Carries the ui-host calls of plugins into the app's UI. Each isolate has
/// its own; one without a navigator (alarm, FCM) has no UI to show.
class PluginUiBus extends ChangeNotifier {
  PluginUiBus._();

  static final PluginUiBus instance = PluginUiBus._();

  final _invalidated = <({String plugin, String surface})>{};
  final _invalidations = StreamController<PluginInvalidation>.broadcast();

  /// Every invalidation, also for surfaces no PluginView shows (home cards)
  Stream<PluginInvalidation> get invalidations => _invalidations.stream;

  final _sheets = <String, ModalRoute<Object?>>{};

  /// Takes the pending invalidation of [surface], false when there is none.
  /// PluginView asks on every notification and forgets what it picks up.
  bool takeInvalidation(String plugin, String surface) =>
      _invalidated.remove((plugin: plugin, surface: surface));

  Future<String?> handle(String plugin, UiCall call) async {
    switch (call) {
      case UiInvalidate(:final surface):
        final key = (plugin: plugin, surface: surface);
        if (_invalidated.add(key)) {
          _invalidations.add(key);
          notifyListeners();
        }
        return null;
      case UiToast(:final text):
        showInfoToast(_context, text);
        return null;
      case UiShowSheet(:final id):
        final surface = 'sheet:$id';
        ModalRoute<Object?>? route;
        await showFirkaModalSheet<void>(
          _context,
          builder: (context) {
            route ??= ModalRoute.of(context);
            _sheets[surface] = route!;
            return FirkaCard.single(
              padding: const EdgeInsets.all(20),
              child: PluginSheet(pluginId: plugin, surface: surface),
            );
          },
        ).whenComplete(() => _sheets.remove(surface));
        return null;
      case UiClose(:final surface):
        final sheet = _sheets[surface];
        if (sheet != null && sheet.isCurrent) sheet.navigator?.pop();
        return null;
      case UiShowPopup(:final title, :final body, :final actions):
        return showDialog<String>(
          context: _context,
          builder: (context) => Dialog(
            backgroundColor: Colors.transparent,
            child: FirkaCard.single(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Text(
                    title,
                    style: appStyle.fonts.H_H2.apply(
                      color: appStyle.colors.textPrimary,
                    ),
                  ),
                  Text(
                    body,
                    style: appStyle.fonts.B_16R.apply(
                      color: appStyle.colors.textSecondary,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (i, action) in actions.indexed)
                        pillButton(
                          action.$2,
                          primary: i == 0,
                          onTap: () => Navigator.of(context).pop(action.$1),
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

  BuildContext get _context {
    final context = navigatorKey.currentContext;
    if (context == null) {
      throw const PluginHostException(
        wit.HostErrorInvalid('no ui in background'),
      );
    }
    return context;
  }
}

/// A plugin's sheet surface inside a Firka modal sheet
class PluginSheet extends StatelessWidget {
  const PluginSheet({super.key, required this.pluginId, required this.surface});

  final String pluginId;
  final String surface;

  @override
  Widget build(BuildContext context) =>
      PluginView(pluginId: pluginId, surface: surface);
}
