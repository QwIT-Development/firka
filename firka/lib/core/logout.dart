import 'dart:async';

import 'package:firka_common/data/isar_writes.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:isar_community/isar.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/app/initialization.dart';
import 'package:firka/services/notification_delivery_service.dart';

/// Logs the active account out and goes to the next account, or to the login
/// screen when it was the last one.
Future<void> logOut(AppInitialization data) async {
  try {
    // the client is missing when the token expired, the account still goes
    final active =
        data.client?.cache.token.key ?? data.settings.getSelectedToken()?.key;
    if (active == null) throw StateError('no account is selected');

    try {
      await data.client?.cache.clearAccountData();
    } catch (e) {
      logger.warning('[Logout] Failed to clear cached data: $e');
    }

    await isarWrite(
      () => data.isar.writeTxn(() => data.isar.tokenModels.delete(active)),
    );
    await data.settings.setSelectedAccountKey(0);
    unawaited(data.plugins.dispatch(AccountRemovedHook(active)));

    final accounts = await data.isar.tokenModels.where().findAll();

    await initializeApp();

    appRouter?.go(accounts.isEmpty ? '/login' : '/home');

    // the account is already gone, so being offline or Google not answering
    // can't keep anyone logged in. the notifications stop in the background
    unawaited(
      NotificationDeliveryService.onUserLogout().catchError(
        (Object e) =>
            logger.warning('[Logout] Could not unregister notifications: $e'),
      ),
    );
  } catch (e, st) {
    logger.shout('[Logout] Failed: $e', e, st);
    appRouter?.go('/login');
  }
}
