import "dart:async";
import "dart:io";

import "package:permission_handler/permission_handler.dart";

import "package:firka/app/app_state.dart";
import "package:firka/app/initialization.dart";
import "package:firka/core/dev/mock_backend.dart";
import "package:firka/services/fcm_service.dart";
import "package:firka/services/calendar_sync_service.dart";
import "package:firka/services/notification_delivery_service.dart";
import "package:firka/services/progress_notification_service.dart";
import "package:firka/services/wear_sync_helper.dart";
import "package:firka/core/theme_palette.dart";
import "package:firka/core/theme_sync.dart";
import "package:firka/ui/phone/screens/themes/builtin_theme_id.dart";
import "package:firka_common/ui/theme/core_theme.dart";

import "package:firka/data/widget.dart";
import "setting.dart";
import "settings_repository.dart";
import "settings_schema.dart";
import "package:firka_common/core/subject_overrides.dart";
import "package:firka_common/data/models/grade_cache_model.dart";
import "package:firka/core/settings.dart";

/// Registers the side effects that used to live as `postUpdate` closures on
/// each SettingsItem. Called once after the repository is loaded at startup.
void registerSettingsEffects(
  SettingsRepository repo,
  AppInitialization initData,
) {
  void syncCalendar() {
    if (initDone && initData.client != null) {
      unawaited(CalendarSyncService.sync(initData.client!));
    }
  }

  repo.onChange(SettingsRegistry.language, (_) async {
    await initLang(initData);
    initData.homeRefreshCubit.requestRefresh();
    await WidgetCacheHelper.updateWidgetCacheFromIsar();
    await ProgressNotificationService.syncStrings(initData.l10n);
    syncCalendar();
  });

  Future<void> rewritePlugins(Object? _) async =>
      initData.plugins.setRewriteBase(MockBackend.base);
  repo.onChange(SettingsRegistry.mockBackendEnabled, rewritePlugins);
  repo.onChange(SettingsRegistry.mockBackendUrl, rewritePlugins);

  repo.onChange(SettingsRegistry.demoMode, (on) async {
    GradeCacheModel.demo = on;
    initData.themeCubit.refresh();
    initData.homeRefreshCubit.requestRefresh();
  });

  repo.onChange(SettingsRegistry.themeBrightness, (_) async {
    if (Settings.selectedCoreThemeId.value == "m3e") {
      await regenerateM3eTheme();
    }
    initTheme(initData);
    initData.themeCubit.refresh();
    initData.homeRefreshCubit.requestRefresh();
  });

  Future<void> refreshTitleStyle(_) async {
    initTheme(initData);
    initData.themeCubit.refresh();
    initData.homeRefreshCubit.requestRefresh();
  }

  repo.onChange(SettingsRegistry.titleFont, refreshTitleStyle);
  repo.onChange(SettingsRegistry.titleWeight, refreshTitleStyle);
  repo.onChange(SettingsRegistry.titleCapitalization, refreshTitleStyle);

  Future<void> refreshPresetTheme(_) async {
    if (Settings.selectedCoreThemeId.value == "m3e") {
      await regenerateM3eTheme();
    }
    if (isBuiltinThemeId(Settings.selectedThemeId.value)) {
      final next = composeBuiltinThemeId(
        Settings.selectedCoreThemeId.value,
        Settings.selectedGradeThemeId.value,
      );
      if (next != Settings.selectedThemeId.value) {
        await Settings.selectedThemeId.setSilently(next);
      }
    }
    initTheme(initData);
    initData.themeCubit.refresh();
    initData.homeRefreshCubit.requestRefresh();
    // Other devices of the account follow the switch
    await pushThemeSelection(repo);
  }

  repo.onChange(SettingsRegistry.ttCompact, (_) async {
    initData.homeRefreshCubit.requestRefresh();
  });

  repo.onChange(SettingsRegistry.leftHandedMode, (_) async {
    initData.homeRefreshCubit.requestRefresh();
  });

  // Turned back on, the account's theme comes back right away
  repo.onChange(SettingsRegistry.syncAccountTheme, (on) async {
    if (on) await syncThemeFromServer(repo);
  });

  repo.onChange(SettingsRegistry.subjectOverrides, (json) async {
    loadSubjectOverrides(json);
    initData.homeRefreshCubit.requestRefresh();
    syncCalendar();
    // The watch gets the renames, icons and excusals with its lessons
    if (initDone && initData.client != null && isWearOsSupportEnabled()) {
      unawaited(
        WatchSyncHelper.runWearSyncInForeground(
          initData.client!,
          fromCache: true,
        ).catchError((Object e) => logger.warning('Wear sync failed: $e')),
      );
    }
  });

  repo.onChange(SettingsRegistry.selectedCoreThemeId, refreshPresetTheme);
  repo.onChange(SettingsRegistry.selectedGradeThemeId, refreshPresetTheme);
  repo.onChange(SettingsRegistry.selectedThemeId, refreshPresetTheme);

  Future<void> refreshCustomColors(_) async {
    initTheme(initData);
    initData.themeCubit.refresh();
    initData.homeRefreshCubit.requestRefresh();
    // persist the new colors into the selected user theme
    scheduleActiveThemeSave(repo);
  }

  for (final setting in [
    SettingsRegistry.customGradeColor5,
    SettingsRegistry.customGradeColor4,
    SettingsRegistry.customGradeColor3,
    SettingsRegistry.customGradeColor2,
    SettingsRegistry.customGradeColor1,
    SettingsRegistry.customAccentColorLight,
    SettingsRegistry.customAccentColorDark,
    SettingsRegistry.customBackgroundColorLight,
    SettingsRegistry.customBackgroundColorDark,
    SettingsRegistry.customCardColorLight,
    SettingsRegistry.customCardColorDark,
    SettingsRegistry.customButtonColorLight,
    SettingsRegistry.customButtonColorDark,
    SettingsRegistry.customSecondaryColorLight,
    SettingsRegistry.customSecondaryColorDark,
    SettingsRegistry.customTextColorLight,
    SettingsRegistry.customTextColorDark,
    SettingsRegistry.customTextSecondaryColorLight,
    SettingsRegistry.customTextSecondaryColorDark,
    SettingsRegistry.customTextTertiaryColorLight,
    SettingsRegistry.customTextTertiaryColorDark,
    SettingsRegistry.customShadowColorLight,
    SettingsRegistry.customShadowColorDark,
    SettingsRegistry.customSuccessColorLight,
    SettingsRegistry.customSuccessColorDark,
    SettingsRegistry.customWarningAccentColorLight,
    SettingsRegistry.customWarningAccentColorDark,
    SettingsRegistry.customWarningTextColorLight,
    SettingsRegistry.customWarningTextColorDark,
    SettingsRegistry.customWarningCardColorLight,
    SettingsRegistry.customWarningCardColorDark,
    SettingsRegistry.customErrorAccentColorLight,
    SettingsRegistry.customErrorAccentColorDark,
    SettingsRegistry.customErrorTextColorLight,
    SettingsRegistry.customErrorTextColorDark,
    SettingsRegistry.customErrorCardColorLight,
    SettingsRegistry.customErrorCardColorDark,
    SettingsRegistry.customBackgroundGradientLight,
    SettingsRegistry.customBackgroundGradientDark,
  ]) {
    repo.onChange(setting, refreshCustomColors);
  }

  repo.onChange(SettingsRegistry.wearOsSupport, (enabled) async {
    if (!Platform.isAndroid) return;
    if (enabled && initDone) {
      final notifStatus = await Permission.notification.status;
      if (notifStatus.isDenied || notifStatus.isPermanentlyDenied) {
        await Permission.notification.request();
      }
      await WatchSyncHelper.startWearSyncServiceWithFreshCache(
        initData.client!,
        initData.appDir.path,
      );
    } else {
      await WatchSyncHelper.stopWearSyncService();
    }
  });

  repo.onChange(SettingsRegistry.notifyAll, (_) async {
    await NotificationDeliveryService.syncDeliveryBackend();
    await ProgressNotificationService.sync();
    syncCalendar();
  });

  repo.onChange(SettingsRegistry.notificationDeliveryMethod, (_) async {
    await NotificationDeliveryService.syncDeliveryBackend();
  });

  repo.onChange(SettingsRegistry.progressNotificationEnabled, (_) async {
    await ProgressNotificationService.sync();
  });

  repo.onChange(SettingsRegistry.notifyWakeupInterval, (_) async {
    await NotificationDeliveryService.handleWakeupIntervalChange();
  });

  for (final setting in [
    SettingsRegistry.notifyGrades,
    SettingsRegistry.notifyHomeworkTests,
    SettingsRegistry.notifyAbsences,
    SettingsRegistry.notifyLessons,
    SettingsRegistry.notifyMessages,
  ]) {
    repo.onChange(setting, (_) async {
      await FcmService.updatePreferences();
    });
  }

  for (final setting in <Setting<Object?>>[
    SettingsRegistry.calendarSyncLocation,
    SettingsRegistry.calendarSyncCancelled,
    SettingsRegistry.calendarSyncMarkTests,
    SettingsRegistry.calendarSyncTopic,
    SettingsRegistry.calendarSyncTeacher,
    SettingsRegistry.calendarSyncRenames,
  ]) {
    repo.onChange(setting, (_) async => syncCalendar());
  }
}
