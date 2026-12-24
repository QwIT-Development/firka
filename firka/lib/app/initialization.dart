import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:firka_common/data/isar_writes.dart';
import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show HSLColor;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:firka/plugins/plugin_bootstrap.dart';
import 'package:firka/plugins/plugin_updater.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/app/backend_neutral_migration.dart';
import 'package:firka/api/client/school_client.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:firka/services/calendar_sync_service.dart';
import 'package:firka/services/notification_delivery_service.dart';
import 'package:firka/services/progress_notification_service.dart';
import 'package:firka/data/widget.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/core/settings/settings_effects.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/core/theme_palette.dart';
import 'package:firka_common/data/models/grade_cache_model.dart';
import 'package:firka/core/settings/title_font.dart';
import 'package:firka/l10n/app_localizations_de.dart';
import 'package:firka/l10n/app_localizations_en.dart';
import 'package:firka/l10n/app_localizations_hu.dart';
import 'package:firka/core/swear_generator.dart';
import 'package:firka/ui/phone/screens/themes/builtin_theme_id.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/theme/core_theme.dart';
import 'package:intl/intl.dart';
import 'package:firka/core/theme_sync.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:isar_community/isar.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firka_common/core/subject_overrides.dart';

Future<void> initLang(AppInitialization data) async {
  switch (Settings.language.value) {
    case AppLanguage.hu:
      data.l10n = AppLocalizationsHu();
      break;
    case AppLanguage.en:
      data.l10n = AppLocalizationsEn();
      break;
    case AppLanguage.de:
      data.l10n = AppLocalizationsDe();
      break;
    case AppLanguage.auto:
      switch (ui.PlatformDispatcher.instance.locale.languageCode) {
        case 'hu':
          data.l10n = AppLocalizationsHu();
          break;
        case 'en':
          data.l10n = AppLocalizationsEn();
          break;
        case 'de':
          data.l10n = AppLocalizationsDe();
          break;
      }
      break;
  }
  data.plugins.setLocale(data.l10n.localeName);
}

/// Builds a full style for an explicit brightness, applying all custom color
/// overrides — independent of the device's/app's actual current brightness.
/// Used by [initTheme] itself, and by screens (like the theme editor) that
/// need to preview a brightness other than the one currently on screen.
FirkaStyle buildStyleForBrightness(
  bool isLight, {
  bool? isCustomTheme,
  bool forceCustomColors = false,
  Map<int, String>? colorOverrides,
}) {
  final titleFont = Settings.titleFont.value;
  final titleWeight = Settings.titleWeight.value;
  final fonts = buildAppFonts(
    headingFamily: titleFont.fontFamily,
    headingWeight: titleWeight,
    supportsWeight: titleFont.supportsWeight,
  );
  final coreId = Settings.selectedCoreThemeId.value;
  final gradeId = Settings.selectedGradeThemeId.value;

  final style = styleFor(
    coreId: coreId,
    gradeId: gradeId,
    isLight: isLight,
    fonts: fonts,
  );
  _applyCustomColors(
    style,
    isCustomTheme: isCustomTheme,
    force: forceCustomColors,
    colorOverrides: colorOverrides,
  );
  return style;
}

void initTheme(AppInitialization data) {
  final themeCubit = data.themeCubit;

  final brightness =
      SchedulerBinding.instance.platformDispatcher.platformBrightness;

  appHeadingTextCase = switch (Settings.titleCapitalization.value) {
    TitleCapitalization.lower => HeadingTextCase.lower,
    TitleCapitalization.upper => HeadingTextCase.upper,
    TitleCapitalization.normal => HeadingTextCase.normal,
  };

  final isLight = switch (Settings.themeBrightness.value) {
    ThemeBrightness.light => true,
    ThemeBrightness.dark => false,
    ThemeBrightness.auto => brightness != Brightness.dark,
  };
  themeCubit.setLightMode(isLight);
  appStyle = buildStyleForBrightness(isLight);
  WidgetCacheHelper.appTheme = appStyle;
  // at startup the widgets are refreshed after the first sync instead
  if (initDone) unawaited(WidgetCacheHelper.updateWidgetCacheFromIsar());
}

void _applyCustomColors(
  FirkaStyle style, {
  bool? isCustomTheme,
  bool force = false,
  Map<int, String>? colorOverrides,
}) {
  // colorOverrides lets a theme be rendered from its own share code without
  // writing it into the settings first — see themeCodeOverrides().
  String read(SilentlySettable<String> s) =>
      colorOverrides?[s.setting.id] ?? s.value;

  final colors = style.colors;

  final customActive =
      isCustomTheme ?? !isBuiltinThemeId(Settings.selectedThemeId.value);
  if (!force && !customActive) {
    return;
  }

  colors.grade5 = read(Settings.customGradeColor5).toColorFromHexSetting();
  colors.grade4 = read(Settings.customGradeColor4).toColorFromHexSetting();
  colors.grade3 = read(Settings.customGradeColor3).toColorFromHexSetting();
  colors.grade2 = read(Settings.customGradeColor2).toColorFromHexSetting();
  colors.grade1 = read(Settings.customGradeColor1).toColorFromHexSetting();

  final isLight = style.isLight;

  // themes saved before the limit can still be too clear, so it is applied
  // here as well as in the editor
  colors.accent = opaqueEnough(
    read(
      isLight
          ? Settings.customAccentColorLight
          : Settings.customAccentColorDark,
    ).toColorFromHexSetting(),
  );
  colors.a10p = colors.accent.withAlpha(0x1a);
  colors.a15p = colors.accent.withAlpha(0x26);

  final bgGrad = read(
    isLight
        ? Settings.customBackgroundGradientLight
        : Settings.customBackgroundGradientDark,
  ).toColorListFromHexSetting();

  if (bgGrad.isNotEmpty) {
    colors.backgroundGradient = [for (final c in bgGrad) opaqueEnough(c)];
    colors.background = colors.backgroundGradient!.first;
  } else {
    colors.background = opaqueEnough(
      read(
        isLight
            ? Settings.customBackgroundColorLight
            : Settings.customBackgroundColorDark,
      ).toColorFromHexSetting(),
    );
    colors.backgroundGradient = null;
  }
  colors.background0p = colors.background.withAlpha(0);

  colors.card = opaqueEnough(
    read(
      isLight ? Settings.customCardColorLight : Settings.customCardColorDark,
    ).toColorFromHexSetting(),
  );
  colors.cardTranslucent = colors.card.withAlpha(0x80);

  colors.buttonSecondaryFill = opaqueEnough(
    read(
      isLight
          ? Settings.customButtonColorLight
          : Settings.customButtonColorDark,
    ).toColorFromHexSetting(),
  );

  colors.secondary = opaqueEnough(
    read(
      isLight
          ? Settings.customSecondaryColorLight
          : Settings.customSecondaryColorDark,
    ).toColorFromHexSetting(),
  );
  colors.buttonDisabledIcon = colors.secondary.withAlpha(0x80);

  final customTextLight = read(Settings.customTextColorLight);
  final customTextDark = read(Settings.customTextColorDark);
  final isCustomTextLight =
      customTextLight != SettingsRegistry.customTextColorLight.defaultValue;
  final isCustomTextDark =
      customTextDark != SettingsRegistry.customTextColorDark.defaultValue;

  final textLight = customTextLight.toColorFromHexSetting();
  final textDark = customTextDark.toColorFromHexSetting();
  colors.textPrimary = isLight ? textLight : textDark;

  final customSecLight = read(Settings.customTextSecondaryColorLight);
  final customSecDark = read(Settings.customTextSecondaryColorDark);
  final isCustomSecLight =
      customSecLight !=
      SettingsRegistry.customTextSecondaryColorLight.defaultValue;
  final isCustomSecDark =
      customSecDark !=
      SettingsRegistry.customTextSecondaryColorDark.defaultValue;

  colors.textSecondary = isLight
      ? (isCustomSecLight
            ? customSecLight.toColorFromHexSetting()
            : (isCustomTextLight
                  ? textLight.withAlpha(0xCC)
                  : customSecLight.toColorFromHexSetting()))
      : (isCustomSecDark
            ? customSecDark.toColorFromHexSetting()
            : (isCustomTextDark
                  ? textDark.withAlpha(0xB3)
                  : customSecDark.toColorFromHexSetting()));

  final customTertLight = read(Settings.customTextTertiaryColorLight);
  final customTertDark = read(Settings.customTextTertiaryColorDark);
  final isCustomTertLight =
      customTertLight !=
      SettingsRegistry.customTextTertiaryColorLight.defaultValue;
  final isCustomTertDark =
      customTertDark !=
      SettingsRegistry.customTextTertiaryColorDark.defaultValue;

  colors.textTertiary = isLight
      ? (isCustomTertLight
            ? customTertLight.toColorFromHexSetting()
            : (isCustomTextLight
                  ? textLight.withAlpha(0x80)
                  : customTertLight.toColorFromHexSetting()))
      : (isCustomTertDark
            ? customTertDark.toColorFromHexSetting()
            : (isCustomTextDark
                  ? textDark.withAlpha(0x80)
                  : customTertDark.toColorFromHexSetting()));
  colors.textTeritary = colors.textTertiary;

  colors.textPrimaryLight = textLight;
  colors.textSecondaryLight = isCustomSecLight
      ? customSecLight.toColorFromHexSetting()
      : (isCustomTextLight
            ? textLight.withAlpha(0xCC)
            : customSecLight.toColorFromHexSetting());
  colors.textTertiaryLight = isCustomTertLight
      ? customTertLight.toColorFromHexSetting()
      : (isCustomTextLight
            ? textLight.withAlpha(0x80)
            : customTertLight.toColorFromHexSetting());

  colors.shadowColor = read(
    isLight ? Settings.customShadowColorLight : Settings.customShadowColorDark,
  ).toColorFromHexSetting();

  colors.success = read(
    isLight
        ? Settings.customSuccessColorLight
        : Settings.customSuccessColorDark,
  ).toColorFromHexSetting();

  // Warnings follow grade 2 and errors grade 1, their text and card are
  // worked out from that one color, like the built-in themes have them
  final warning = _alertShades(colors.grade2, isLight: isLight);
  colors.warningAccent = colors.grade2;
  colors.warning15p = colors.grade2.withAlpha(0x26);
  colors.warningText = warning.text;
  colors.warningCard = warning.card;

  final error = _alertShades(colors.grade1, isLight: isLight);
  colors.errorAccent = colors.grade1;
  colors.error15p = colors.grade1.withAlpha(0x26);
  colors.errorText = error.text;
  colors.errorCard = error.card;
}

/// The readable text and the faint card of an alert in [accent]'s hue.
({Color text, Color card}) _alertShades(Color accent, {required bool isLight}) {
  final hsl = HSLColor.fromColor(accent);
  return (
    text: hsl
        .withSaturation(hsl.saturation * 0.7)
        .withLightness(isLight ? 0.33 : 0.79)
        .toColor(),
    card: hsl
        .withSaturation(isLight ? 0.75 : 0.8)
        .withLightness(isLight ? 0.92 : 0.07)
        .toColor(),
  );
}

DateTime? _lastInitDataAt;
String? _lastInitDataUsername;
Future<void> _notificationsReady = Future.value();

Future<void> _initData(AppInitialization init) async {
  // An update ships ".Default" enabled, which would leave anyone already on a
  // custom icon with two launcher entries. Needs the settings, so it cannot
  // run with the rest of the platform setup in initializeApp().
  if (Platform.isAndroid) {
    final icon = Settings.appIcon.value;
    unawaited(
      const MethodChannel("firka.app/main")
          .invokeMethod("reconcile_icon", {
            "icon": icon == "original" ? null : icon,
          })
          .catchError((Object e) {
            logger.warning("[Init] reconcile_icon failed: $e");
            return null;
          }),
    );
  }

  // Old cacheKey scheme could collide across dates; wipe once so stale
  // rows don't linger until their date range naturally resyncs.
  if (!Settings.lessonCacheKeyMigrationDone.value) {
    await isarWrite(
      () => isarInit.writeTxn(() => isarInit.lessonCacheModels.clear()),
    );
    await Settings.lessonCacheKeyMigrationDone.set(true);
    logger.info(
      "[Init] One-time migration: cleared the lesson cache to drop rows "
      "keyed under the pre-fix cacheKey scheme",
    );
  }

  await migrateBackendNeutralCacheOnce(isarInit);

  final selectedThemeId = Settings.selectedThemeId.value;
  final normalized = normalizeSelectedThemeId(selectedThemeId);
  if (normalized != selectedThemeId) {
    await Settings.selectedThemeId.set(normalized);
  }
  await initLang(init);
  await regenerateM3eTheme();
  initTheme(init);

  var dispatcher = SchedulerBinding.instance.platformDispatcher;

  dispatcher.onPlatformBrightnessChanged = () async {
    await regenerateM3eTheme();
    initTheme(init);
  };

  dispatcher.onLocaleChanged = () {
    final isAutoLanguage = Settings.language.value == AppLanguage.auto;
    if (!isAutoLanguage) {
      return;
    }

    final previousLocale = init.l10n.localeName;
    unawaited(() async {
      await initLang(init);
      final nextLocale = init.l10n.localeName;
      if (previousLocale != nextLocale) {
        logger.info(
          "[Init] System locale changed in auto mode: $previousLocale -> $nextLocale",
        );
        await ProgressNotificationService.syncStrings(init.l10n);
      }
      init.themeCubit.refresh();
    }());
  };

  var token = init.settings.getSelectedToken();
  if (token != null && !init.usable(token)) {
    // its plugin is off, so move to an account that still works
    final tokens = await init.isar.tokenModels.where().findAll();
    token = tokens.where(init.usable).firstOrNull;
    if (token != null) await init.settings.setSelectedAccountKey(token.key);
  }
  if (token == null) {
    logger.warning("[Init] No token available!");
    init.client = null;
    return;
  }

  // the first frame only needs the cache, and on a slow phone everything
  // started before it is shown takes cpu away from drawing it
  final firstFrame = WidgetsBinding.instance.waitUntilFirstFrameRasterized;

  // the owner of a shared theme keeps editing it, so catch up on app open
  unawaited(firstFrame.then((_) => refreshSharedThemes(init.settings)));
  // Another device of the account may have switched theme meanwhile
  unawaited(firstFrame.then((_) => syncThemeFromServer(init.settings)));

  // _initData reruns on ordinary resumes too (Android can recreate the
  // Activity/engine without a real config change), and used to always
  // build a fresh SchoolClient — discarding its in-flight guards and
  // letting two resumes race. Reuse the client within a short cooldown.
  const initCooldown = Duration(minutes: 2);
  final lastInit = _lastInitDataAt;
  if (init.client != null &&
      _lastInitDataUsername == token.username &&
      lastInit != null &&
      DateTime.now().difference(lastInit) < initCooldown) {
    logger.info(
      "[Init] Reusing existing school client for ${token.username} "
      "(resynced within the last ${initCooldown.inMinutes}m)",
    );
    return;
  }
  _lastInitDataAt = DateTime.now();
  _lastInitDataUsername = token.username;

  logger.fine("Initializing school client as: ${token.username}");
  init.client = SchoolClient(token);
  final client = init.client!;

  unawaited(() async {
    await firstFrame;

    // A resumed session (app reopened with an already-logged-in account)
    // never goes through login_finish.dart's onUserLogin call, so without
    // this the FCM token would only ever get (re-)registered for a user who
    // explicitly logs out and back in. Safe to call on every startup:
    // onUserLogin() itself no-ops if notifyAll is off or permission is denied.
    // it also no-ops before fcm is initialised, hence the wait
    unawaited(
      _notificationsReady.then(
        (_) => NotificationDeliveryService.onUserLogin(client: client),
      ),
    );

    // The widgets are refreshed after the sync below. A refresh sent during
    // it waits on the main thread the sync is holding, and Android kills the
    // app for not answering.
    unawaited(ProgressNotificationService.checkAndStartOnMorning());

    // Don't block first paint on the network: render whatever is already
    // cached, then stream in student/timetable/grades/etc. as they arrive.
    try {
      await init.client!.init();
    } catch (e) {
      logger.warning("[Init] Failed to initialize SchoolClient: $e");
      if (!isSessionExpired(e)) {
        init.toastCubit.setActiveToast(.error, e);
      }
    }
    init.homeRefreshCubit.requestRefresh();

    await init.client!.renewCache(reInit: false);
    unawaited(CalendarSyncService.sync(init.client!));
    await WidgetCacheHelper.updateWidgetCacheFromIsar();
    unawaited(ProgressNotificationService.checkAndStartIfActive());
    init.homeRefreshCubit.requestRefresh();
  }());

  final dataDir = await getApplicationDocumentsDirectory();
  var pfpFile = File(p.join(dataDir.path, "profile.webp"));

  if (await pfpFile.exists()) {
    init.profilePicture = await pfpFile.readAsBytes();
  }

  init.homeRefreshCubit.requestRefresh();
}

Future<void> initializeApp() async {
  if (initDone) {
    await initData.settings.loadAll();
    loadSubjectOverrides(Settings.subjectOverrides.value);
    await _initData(initData);
    return;
  }
  final isar = await initDB();
  final tokens = await isar.tokenModels.where().findAll();

  logger.finest('Token count: ${tokens.length}');

  var devInfoFetched = false;
  var devInfo = DeviceInfo("SM-A705FN", "11", "30");

  try {
    if (Platform.isAndroid) {
      const channel = MethodChannel("firka.app/main");
      final rawInfo = ((await channel.invokeMethod("get_info")) as String)
          .split(";");

      devInfo = DeviceInfo(rawInfo[0], rawInfo[1], rawInfo[2]);
      devInfoFetched = true;
    }
  } catch (e) {
    if (e is Error) {
      logger.shout("Error in initializeApp()", e.toString(), e.stackTrace);
    } else {
      logger.shout("Error in initializeApp()", e.toString());
    }
  }

  logger.fine("Fetched device info: ${devInfoFetched ? "yes" : "no"}");
  logger.fine("Using device info: ${devInfo.toString()}");

  initData = AppInitialization(
    isar: isar,
    appDir: await getApplicationDocumentsDirectory(),
    devInfo: devInfo,
    packageInfo: await PackageInfo.fromPlatform(),
    settings: SettingsRepository(isar),
    l10n: AppLocalizationsHu(),
    navigatorKey: navigatorKey,
  );
  initData.settings.cubit = initData.settingsCubit;
  Settings = initData.settings;
  await Settings.loadAll();
  loadSubjectOverrides(Settings.subjectOverrides.value);
  registerSettingsEffects(initData.settings, initData);
  // demo mode only lasts until the app is closed, so a forgotten switch never
  // leaves someone looking at made-up grades
  GradeCacheModel.demo = false;
  if (Settings.demoMode.value) {
    await initData.settings.setSilently(SettingsRegistry.demoMode, false);
  }
  await openPlugins(initData, headless: false);

  // nothing on the first frame needs notifications, and starting them here
  // held the splash: the alarm service boots a second flutter engine, and
  // the permission prompt waited for an answer
  _notificationsReady = WidgetsBinding.instance.waitUntilFirstFrameRasterized
      .then((_) async {
        try {
          await NotificationDeliveryService.initialize().timeout(
            const Duration(seconds: 8),
          );
        } on TimeoutException catch (e, st) {
          logger.warning(
            'NotificationDeliveryService init timed out: $e',
            e,
            st,
          );
        } catch (e, st) {
          logger.severe(
            'Failed to initialize NotificationDeliveryService: $e',
            e,
            st,
          );
        }
      });

  await _initData(initData);

  initDone = true;
  unawaited(
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) async {
      await initData.plugins.dispatch(const AppStartHook());
      // headless runs are too short to wait for downloads, and only the UI
      // isolate shows a staged update
      unawaited(PluginUpdater(initData.plugins).check());
    }),
  );
}

Future<void> setupLogging() async {
  final jwtPattern = RegExp(
    r'([A-Za-z0-9-_]+)\.([A-Za-z0-9-_]+)\.([A-Za-z0-9-_]+)',
  );
  final omPattern = RegExp(r'(\d{3})(\d{6})([A-Za-z0-9]?)');
  final refreshTokenPattern = RegExp(
    r'"(?=.{21,}$)([A-Z0-9]+-[A-Z0-9_\-.~+]*)"',
  );

  final docs = await getApplicationDocumentsDirectory();

  Future<void> deleteOldLogFiles() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(docs.path);
    if (!dir.existsSync()) return;

    final now = DateTime.now();
    final cutoff = now.subtract(Duration(days: 30));

    final logFileRegex = RegExp(r'^(\d{4})_(\d{2})_(\d{2})\.log$');

    for (final entity in dir.listSync()) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final m = logFileRegex.firstMatch(name);
      if (m == null) continue;

      try {
        final y = int.parse(m.group(1)!);
        final mo = int.parse(m.group(2)!);
        final d = int.parse(m.group(3)!);
        final fileDate = DateTime(y, mo, d);
        if (fileDate.isBefore(
          DateTime(cutoff.year, cutoff.month, cutoff.day),
        )) {
          logger.info("Removing old log file: $name");
          await entity.delete();
        }
      } catch (_) {
        // ignore parse/delete errors
      }
    }
  }

  String logFilePathForDate(DateTime dt) {
    final fileName = "${DateFormat("yyyy_MM_dd").format(dt)}.log";
    return Directory(docs.path).uri.resolve(fileName).toFilePath();
  }

  File fileForDate(DateTime dt) {
    final path = logFilePathForDate(dt);
    final file = File(path);
    if (!file.existsSync()) file.createSync(recursive: true);
    return file;
  }

  String censorLog(String msg) {
    return msg
        .replaceAll(jwtPattern, '***')
        .replaceAllMapped(omPattern, (match) {
          return "${match.group(1)}******${match.group(3)}";
        })
        .replaceAll(refreshTokenPattern, '"***"');
  }

  hierarchicalLoggingEnabled = true;
  logger.level = Level.ALL;

  DateTime currentDate = DateTime.now();
  IOSink sink = fileForDate(currentDate).openWrite(mode: FileMode.append);

  logger.onRecord.listen((record) {
    final now = DateTime.now();
    if (now.year != currentDate.year ||
        now.month != currentDate.month ||
        now.day != currentDate.day) {
      sink.flush();
      sink.close();
      currentDate = now;
      sink = fileForDate(currentDate).openWrite(mode: FileMode.append);
    }

    // child loggers like Firka.FcmService keep their name in the line
    final source = record.loggerName == logger.name
        ? ''
        : '[${record.loggerName.split('.').last}] ';
    final censored = censorLog('$source${record.message}');
    final timestamp = DateFormat('yyyy-MM-dd HH:mm:ss.SSS').format(now);
    final level = record.level.name;
    final line = '[$timestamp] [$level] [$censored]';
    sink.writeln(line);

    debugPrint(
      "[Firka] [${record.level.name}] ${kDebugMode ? '$source${record.message}' : censored}",
    );
  });

  unawaited(deleteOldLogFiles());

  // only the error page uses these, so they do not hold up the splash
  unawaited(
    loadDirtyWords().catchError((Object e, StackTrace st) {
      logger.severe('Failed to load dirty words: $e', e, st);
    }),
  );
}
