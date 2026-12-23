import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:firka/core/dev/mock_backend.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka_api/firka_api.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firka/api/client/school_client.dart';
import 'package:kreta_api/kreta_api.dart';
import 'package:firka/core/bloc/home_refresh_cubit.dart';
import 'package:firka/core/bloc/profile_picture_cubit.dart';
import 'package:firka/core/bloc/toast_cubit.dart';
import 'package:firka/core/bloc/settings_cubit.dart';
import 'package:firka/core/bloc/theme_cubit.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/l10n/app_localizations.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:isar_community/isar.dart';
import 'dart:io';

late final Logger logger;

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
late AppInitialization initData;
bool initDone = false;

/// Set when app router is created; used for deep links and notifications.
GoRouter? appRouter;

final dio = Dio();
final isBeta = true;

class DeviceInfo {
  String model;

  String versionRelease;
  String versionSdkInt;

  DeviceInfo(this.model, this.versionRelease, this.versionSdkInt);

  @override
  String toString() {
    return "DeviceInfo(model = \"$model\", versionRelease = \"$versionRelease\""
        ", versionSdkInt = \"$versionSdkInt\"";
  }
}

class AppInitialization {
  final Isar isar;
  final Directory appDir;
  final PackageInfo packageInfo;
  final DeviceInfo devInfo;
  SchoolClient? client;
  bool hasWatchListener = false;

  /// Set by the wear pairing modal; called when watch sends init_done or sync_done to dismiss the sheet.
  void Function()? dismissWearPairingSheet;
  Uint8List? profilePicture;
  SettingsRepository settings;
  final ThemeCubit themeCubit = ThemeCubit();
  final SettingsCubit settingsCubit = SettingsCubit();
  final ProfilePictureCubit profilePictureCubit = ProfilePictureCubit();
  final ToastCubit toastCubit = ToastCubit();
  final HomeRefreshCubit homeRefreshCubit = HomeRefreshCubit();
  AppLocalizations l10n;
  final GlobalKey<NavigatorState> navigatorKey;

  /// Opened by [initializeApp] or [bootstrapHeadless] right after the database
  late final PluginManager plugins;

  /// Built in until KRÉTA moves into its plugin
  late final SchoolBackend _kreta = KretaBackend(
    BackendHost(
      dio: dio,
      rewriteUrl: MockBackend.rewrite,
      deviceModel: devInfo.model,
      osVersion: devInfo.versionRelease,
      sdkVersion: devInfo.versionSdkInt,
    ),
  );

  /// Plugins can be turned on and off while the app runs
  BackendRegistry get backends =>
      BackendRegistry([_kreta, ...plugins.backends]);

  AppInitialization({
    required this.isar,
    required this.appDir,
    required this.devInfo,
    required this.packageInfo,
    required this.settings,
    required this.l10n,
    required this.navigatorKey,
  });
}
