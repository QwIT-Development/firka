import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:watch_connectivity/watch_connectivity.dart';

import 'package:firka/api/client/school_client.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/services/fcm_headless_bootstrap.dart';
import 'package:firka/services/wear_sync_cache.dart';
import 'package:firka_common/core/subject_overrides.dart';

/// Background isolate entrypoint for Wear sync (Android).
/// Native invokes with MethodCall 'request_sync' and arguments: {cachePath, appDirPath}.
@pragma('vm:entry-point')
void wearSyncBackgroundEntrypoint() {
  WidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.firka/wear_sync_background');
  channel.setMethodCallHandler((MethodCall call) async {
    if (call.method != 'request_sync') return null;
    if (!Platform.isAndroid) return null;
    final args = call.arguments as Map<dynamic, dynamic>?;
    final cachePath = args?['cachePath'] as String?;
    final appDirPath = args?['appDirPath'] as String?;
    if (cachePath == null || appDirPath == null) return null;
    try {
      // buildWearSyncPayload reads Settings, and SchoolClient reads initData.
      await bootstrapHeadless();
      // This isolate outlives many syncs, while the phone UI keeps changing
      // lastSeen and the surprise grades setting.
      await Settings.loadAll();
      // The lessons go to the watch with the student's renames and excusals
      loadSubjectOverrides(Settings.subjectOverrides.value);
      final token = Settings.getSelectedToken();
      if (token == null || !initData.usable(token)) return null;
      final client = SchoolClient(token);
      final payload = await buildWearSyncPayload(client);
      if (payload == null) return null;
      await writeWearSyncCache(cachePath, payload);
      final wc = WatchConnectivity();
      await wc.sendMessage(<String, dynamic>{
        'data': jsonEncode(<String, dynamic>{'id': 'sync_data', ...payload}),
      });
      return true;
    } catch (e, st) {
      debugPrint('[WearSyncBackground] Error: $e $st');
      return null;
    }
  });
}
