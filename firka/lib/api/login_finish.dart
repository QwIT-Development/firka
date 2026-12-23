import 'package:firka_common/data/isar_writes.dart';
import "package:firka/app/app_state.dart";
import "package:firka/app/initialization.dart";
import "package:firka/core/privacy.dart";
import "package:firka/core/theme_sync.dart";
import "package:firka/services/notification_delivery_service.dart";
import "package:firka_common/data/models/token_model.dart";
import "package:firka_api/firka_api.dart";

Future<void> completeLogin(
  AppInitialization data,
  BackendSession session,
) async {
  var tokenModel = TokenModel.fromSession(session);

  await isarWrite(
    () => data.isar.writeTxn(() => data.isar.tokenModels.put(tokenModel)),
  );

  await data.settings.setSelectedAccountKey(tokenModel.key);
  // the login screen says logging in accepts the privacy policy
  await acceptPrivacyPolicy();
  await initializeApp();

  // this account may already have a theme stored server side
  await syncThemeFromServer(data.settings);

  if (data.client != null) {
    await NotificationDeliveryService.onUserLogin(client: data.client!);
  }
}
