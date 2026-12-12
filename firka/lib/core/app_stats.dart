import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/privacy.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';

const _url = 'https://api.firka.app/v1/app/usage';

/// The id is replaced after this long, so one phone can't be followed forever
const _idLifetime = Duration(days: 396);

/// Tells the server the app was opened, for the anonymous statistics on
/// services.firka.app. Sends a random install id, the app version, the
/// platform, the OS version and the app language, nothing from Kréta. When the
/// user turned the statistics off, asks the server to delete the id's rows.
/// Sends nothing while logged out, or until the current privacy policy is
/// accepted.
Future<void> reportAppUsage(AppInitialization data) async {
  if (!kReleaseMode) return;
  try {
    if (!Settings.usageStats.value) {
      final id = Settings.installId.value;
      if (id.isEmpty) return;
      await dio.delete('$_url/$id');
      await Settings.installId.set('');
      return;
    }
    // only for a logged-in user who accepted the privacy policy
    if (Settings.getSelectedToken() == null || !await privacyPolicyAccepted()) {
      return;
    }
    await dio.post(
      _url,
      data: {
        'install': await _installId(),
        'version':
            '${data.packageInfo.version}+${data.packageInfo.buildNumber}',
        'platform': Platform.isIOS ? 'ios' : 'android',
        'os': await _osVersion(),
        'lang': data.l10n.localeName,
      },
      options: Options(receiveTimeout: const Duration(seconds: 10)),
    );
  } catch (e) {
    logger.fine('[AppStats] could not send: $e');
  }
}

Future<String> _installId() async {
  final created = DateTime.tryParse(Settings.installIdCreated.value);
  final id = Settings.installId.value;
  if (id.isNotEmpty &&
      created != null &&
      DateTime.now().difference(created) < _idLifetime) {
    return id;
  }
  final fresh = const Uuid().v4();
  await Settings.installId.set(fresh);
  await Settings.installIdCreated.set(DateTime.now().toIso8601String());
  return fresh;
}

/// The Android SDK level or the iOS version
Future<String> _osVersion() async {
  final info = DeviceInfoPlugin();
  if (Platform.isIOS) return (await info.iosInfo).systemVersion;
  return (await info.androidInfo).version.sdkInt.toString();
}
