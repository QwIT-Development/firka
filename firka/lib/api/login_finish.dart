import 'package:firka_common/data/isar_writes.dart';
import "package:firka/app/app_state.dart";
import "package:firka/app/initialization.dart";
import "package:firka/core/settings/settings_schema.dart";
import "package:firka/core/theme_sync.dart";
import "package:firka/services/notification_delivery_service.dart";
import "package:firka_common/data/models/token_model.dart";
import "package:kreta_api/kreta_api.dart";

Future<void> completeLogin(
  AppInitialization data,
  TokenGrantResponse resp,
) async {
  var tokenModel = TokenModel.fromResp(resp);

  await isarWrite(
    () => data.isar.writeTxn(() => data.isar.tokenModels.put(tokenModel)),
  );

  await data.settings.setSelectedAccountKey(tokenModel.key);
  // the login screen says logging in accepts the privacy policy
  await data.settings.set(SettingsRegistry.privacyAccepted, true);
  await initializeApp();

  // this account may already have a theme stored server side
  await syncThemeFromServer(data.settings);

  if (data.client != null) {
    await NotificationDeliveryService.onUserLogin(client: data.client!);
  }
}
