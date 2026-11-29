// GENERATED CODE - DO NOT MODIFY BY HAND

part of "settings_schema.dart";

class SettingsRegistry {
  static const bellDelay = DoubleSetting(
    id: 1001,
    defaultValue: 0,
    min: 0,
    max: 120,
  );
  static const rounding1 = DoubleSetting(
    id: 1002,
    defaultValue: 0.5,
    min: 0.1,
    max: 0.99,
    precision: 2,
  );
  static const rounding2 = DoubleSetting(
    id: 1003,
    defaultValue: 0.5,
    min: 0.1,
    max: 0.99,
    precision: 2,
  );
  static const rounding3 = DoubleSetting(
    id: 1004,
    defaultValue: 0.5,
    min: 0.1,
    max: 0.99,
    precision: 2,
  );
  static const rounding4 = DoubleSetting(
    id: 1005,
    defaultValue: 0.5,
    min: 0.1,
    max: 0.99,
    precision: 2,
  );
  static const classAvgOnGraph = BoolSetting(id: 1006, defaultValue: true);
  static const leftHandedMode = BoolSetting(id: 1007, defaultValue: false);
  static const language = EnumSetting(
    id: 1008,
    defaultValue: AppLanguage.auto,
    values: AppLanguage.values,
  );
  static const appIcon = StringSetting(id: 0, defaultValue: "original");
  static const childProtection = BoolSetting(id: 1010, defaultValue: true);
  static const betaWarning = BoolSetting(id: 1011, defaultValue: false);
  static const ttToastLessonNo = BoolSetting(id: 1012, defaultValue: true);
  static const ttToastTestsAndHw = BoolSetting(id: 1013, defaultValue: true);
  static const ttToastBreaks = BoolSetting(id: 1014, defaultValue: true);
  static const statsForNerds = BoolSetting(id: 1015, defaultValue: false);
  static const developerOptsEnabled = BoolSetting(
    id: 1016,
    defaultValue: false,
  );
  static const themeBrightness = EnumSetting(
    id: 1017,
    defaultValue: ThemeBrightness.auto,
    values: ThemeBrightness.values,
  );
  static const ttToastSubstitution = BoolSetting(id: 1018, defaultValue: true);
  static const ttToastABTimetable = BoolSetting(id: 1023, defaultValue: true);
  static const wearOsSupport = BoolSetting(id: 1024, defaultValue: false);
  static const titleFont = EnumSetting(
    id: 1026,
    defaultValue: TitleFont.montserrat,
    values: TitleFont.values,
  );
  static const titleWeight = DoubleSetting(
    id: 1027,
    defaultValue: 700,
    min: 100,
    max: 900,
    precision: 0,
    step: 100,
  );
  static const titleCapitalization = EnumSetting(
    id: 1028,
    defaultValue: TitleCapitalization.normal,
    values: TitleCapitalization.values,
  );
  static const selectedThemeId = StringSetting(
    id: 1029,
    defaultValue: "builtin-firka-firka",
  );
  static const selectedCoreThemeId = StringSetting(
    id: 1030,
    defaultValue: "firka",
  );
  static const selectedGradeThemeId = StringSetting(
    id: 1031,
    defaultValue: "firka",
  );
  static const mockBackendEnabled = BoolSetting(id: 1032, defaultValue: false);
  static const mockBackendUrl = StringSetting(
    id: 1033,
    defaultValue: "http://10.0.0.144:8090",
  );
  static const lastSeen = StringSetting(id: 1034, defaultValue: "{}");
  static const surpriseGrades = BoolSetting(id: 1035, defaultValue: true);
  static const seasonalAppIcons = BoolSetting(id: 1036, defaultValue: true);
  static const uwuMode = BoolSetting(id: 1037, defaultValue: false);
  static const notifyAll = BoolSetting(id: 1038, defaultValue: true);
  static const notifyGrades = BoolSetting(id: 1039, defaultValue: true);
  static const notifyHomeworkTests = BoolSetting(id: 1040, defaultValue: true);
  static const notifyAbsences = BoolSetting(id: 1041, defaultValue: true);
  static const notifyLessons = BoolSetting(id: 1042, defaultValue: true);
  static const notifyMessages = BoolSetting(id: 1043, defaultValue: true);
  static const notifyMutedSubjects = StringSetting(
    id: 1044,
    defaultValue: "[]",
  );
  static const notifyWakeupInterval = EnumSetting(
    id: 1045,
    defaultValue: NotifyWakeupInterval.hourly,
    values: NotifyWakeupInterval.values,
  );
  static const fcmDebugNotifyOnMessage = BoolSetting(
    id: 1046,
    defaultValue: false,
  );
  static const notificationDeliveryMethod = EnumSetting(
    id: 1047,
    defaultValue: NotificationDeliveryMethod.auto,
    values: NotificationDeliveryMethod.values,
  );
  static const lessonCacheKeyMigrationDone = BoolSetting(
    id: 1048,
    defaultValue: false,
  );
  static const progressNotificationEnabled = BoolSetting(
    id: 1049,
    defaultValue: false,
  );
  static const customGradeColor5 = StringSetting(
    id: 1050,
    defaultValue: "0xFF22CCAD",
  );
  static const customGradeColor4 = StringSetting(
    id: 1051,
    defaultValue: "0xFF92EA3B",
  );
  static const customGradeColor3 = StringSetting(
    id: 1052,
    defaultValue: "0xFFF9CF00",
  );
  static const customGradeColor2 = StringSetting(
    id: 1053,
    defaultValue: "0xFFFFA046",
  );
  static const customGradeColor1 = StringSetting(
    id: 1054,
    defaultValue: "0xFFFF54A1",
  );
  static const customAccentColorLight = StringSetting(
    id: 1055,
    defaultValue: "0xFFA7DC22",
  );
  static const customAccentColorDark = StringSetting(
    id: 1056,
    defaultValue: "0xFFA7DC22",
  );
  static const customBackgroundColorLight = StringSetting(
    id: 1057,
    defaultValue: "0xFFFAFFF0",
  );
  static const customBackgroundColorDark = StringSetting(
    id: 1058,
    defaultValue: "0xFF0D1202",
  );
  static const customCardColorLight = StringSetting(
    id: 1059,
    defaultValue: "0xFFF3FBDE",
  );
  static const customCardColorDark = StringSetting(
    id: 1060,
    defaultValue: "0xFF141905",
  );
  static const customButtonColorLight = StringSetting(
    id: 1061,
    defaultValue: "0xFFFEFFFD",
  );
  static const customButtonColorDark = StringSetting(
    id: 1062,
    defaultValue: "0xFF20290B",
  );
  static const customSecondaryColorLight = StringSetting(
    id: 1063,
    defaultValue: "0xFF6E8F1B",
  );
  static const customSecondaryColorDark = StringSetting(
    id: 1064,
    defaultValue: "0xFFCBEE71",
  );
  static const customTextColorLight = StringSetting(
    id: 1065,
    defaultValue: "0xFF394C0A",
  );
  static const customTextColorDark = StringSetting(
    id: 1066,
    defaultValue: "0xFFEAF7CC",
  );
  static const customTextSecondaryColorLight = StringSetting(
    id: 1067,
    defaultValue: "0xCC394C0A",
  );
  static const customTextSecondaryColorDark = StringSetting(
    id: 1068,
    defaultValue: "0xB3EAF7CC",
  );
  static const customTextTertiaryColorLight = StringSetting(
    id: 1069,
    defaultValue: "0x80394C0A",
  );
  static const customTextTertiaryColorDark = StringSetting(
    id: 1070,
    defaultValue: "0x80EAF7CC",
  );
  static const customShadowColorLight = StringSetting(
    id: 1071,
    defaultValue: "0x33647E22",
  );
  static const customShadowColorDark = StringSetting(
    id: 1072,
    defaultValue: "0x26CBEE71",
  );
  static const customSuccessColorLight = StringSetting(
    id: 1073,
    defaultValue: "0xFF92EA3B",
  );
  static const customSuccessColorDark = StringSetting(
    id: 1074,
    defaultValue: "0xFF92EA3B",
  );
  static const customWarningAccentColorLight = StringSetting(
    id: 1075,
    defaultValue: "0xFFFFA046",
  );
  static const customWarningAccentColorDark = StringSetting(
    id: 1076,
    defaultValue: "0xFFFFA046",
  );
  static const customWarningTextColorLight = StringSetting(
    id: 1077,
    defaultValue: "0xFF8F531B",
  );
  static const customWarningTextColorDark = StringSetting(
    id: 1078,
    defaultValue: "0xFFF0B37A",
  );
  static const customWarningCardColorLight = StringSetting(
    id: 1079,
    defaultValue: "0xFFFAEBDC",
  );
  static const customWarningCardColorDark = StringSetting(
    id: 1080,
    defaultValue: "0xFF201203",
  );
  static const customErrorAccentColorLight = StringSetting(
    id: 1081,
    defaultValue: "0xFFFF54A1",
  );
  static const customErrorAccentColorDark = StringSetting(
    id: 1082,
    defaultValue: "0xFFFF54A1",
  );
  static const customErrorTextColorLight = StringSetting(
    id: 1083,
    defaultValue: "0xFF8F1B4F",
  );
  static const customErrorTextColorDark = StringSetting(
    id: 1084,
    defaultValue: "0xFFF59EC5",
  );
  static const customErrorCardColorLight = StringSetting(
    id: 1085,
    defaultValue: "0xFFFADCE9",
  );
  static const customErrorCardColorDark = StringSetting(
    id: 1086,
    defaultValue: "0xFF1E030F",
  );
  static const customBackgroundGradientLight = StringSetting(
    id: 1087,
    defaultValue: "[\"0xFFFAFFF0\",\"0xFFE8F7C8\"]",
  );
  static const customBackgroundGradientDark = StringSetting(
    id: 1088,
    defaultValue: "[\"0xFF0D1202\",\"0xFF1A2405\"]",
  );

  static const all = <Setting>[
    bellDelay,
    rounding1,
    rounding2,
    rounding3,
    rounding4,
    classAvgOnGraph,
    leftHandedMode,
    language,
    appIcon,
    childProtection,
    betaWarning,
    ttToastLessonNo,
    ttToastTestsAndHw,
    ttToastBreaks,
    statsForNerds,
    developerOptsEnabled,
    themeBrightness,
    ttToastSubstitution,
    ttToastABTimetable,
    wearOsSupport,
    titleFont,
    titleWeight,
    titleCapitalization,
    selectedThemeId,
    selectedCoreThemeId,
    selectedGradeThemeId,
    mockBackendEnabled,
    mockBackendUrl,
    lastSeen,
    surpriseGrades,
    seasonalAppIcons,
    uwuMode,
    notifyAll,
    notifyGrades,
    notifyHomeworkTests,
    notifyAbsences,
    notifyLessons,
    notifyMessages,
    notifyMutedSubjects,
    notifyWakeupInterval,
    fcmDebugNotifyOnMessage,
    notificationDeliveryMethod,
    lessonCacheKeyMigrationDone,
    progressNotificationEnabled,
    customGradeColor5,
    customGradeColor4,
    customGradeColor3,
    customGradeColor2,
    customGradeColor1,
    customAccentColorLight,
    customAccentColorDark,
    customBackgroundColorLight,
    customBackgroundColorDark,
    customCardColorLight,
    customCardColorDark,
    customButtonColorLight,
    customButtonColorDark,
    customSecondaryColorLight,
    customSecondaryColorDark,
    customTextColorLight,
    customTextColorDark,
    customTextSecondaryColorLight,
    customTextSecondaryColorDark,
    customTextTertiaryColorLight,
    customTextTertiaryColorDark,
    customShadowColorLight,
    customShadowColorDark,
    customSuccessColorLight,
    customSuccessColorDark,
    customWarningAccentColorLight,
    customWarningAccentColorDark,
    customWarningTextColorLight,
    customWarningTextColorDark,
    customWarningCardColorLight,
    customWarningCardColorDark,
    customErrorAccentColorLight,
    customErrorAccentColorDark,
    customErrorTextColorLight,
    customErrorTextColorDark,
    customErrorCardColorLight,
    customErrorCardColorDark,
    customBackgroundGradientLight,
    customBackgroundGradientDark,
  ];
}

extension SettingsAccessors on SettingsRepository {
  SilentlySettable<double> get bellDelay =>
      SilentlySettable(this, SettingsRegistry.bellDelay);
  SilentlySettable<double> get rounding1 =>
      SilentlySettable(this, SettingsRegistry.rounding1);
  SilentlySettable<double> get rounding2 =>
      SilentlySettable(this, SettingsRegistry.rounding2);
  SilentlySettable<double> get rounding3 =>
      SilentlySettable(this, SettingsRegistry.rounding3);
  SilentlySettable<double> get rounding4 =>
      SilentlySettable(this, SettingsRegistry.rounding4);
  SilentlySettable<bool> get classAvgOnGraph =>
      SilentlySettable(this, SettingsRegistry.classAvgOnGraph);
  SilentlySettable<bool> get leftHandedMode =>
      SilentlySettable(this, SettingsRegistry.leftHandedMode);
  SilentlySettable<AppLanguage> get language =>
      SilentlySettable(this, SettingsRegistry.language);
  SilentlySettable<String> get appIcon =>
      SilentlySettable(this, SettingsRegistry.appIcon);
  SilentlySettable<bool> get childProtection =>
      SilentlySettable(this, SettingsRegistry.childProtection);
  SilentlySettable<bool> get betaWarning =>
      SilentlySettable(this, SettingsRegistry.betaWarning);
  SilentlySettable<bool> get ttToastLessonNo =>
      SilentlySettable(this, SettingsRegistry.ttToastLessonNo);
  SilentlySettable<bool> get ttToastTestsAndHw =>
      SilentlySettable(this, SettingsRegistry.ttToastTestsAndHw);
  SilentlySettable<bool> get ttToastBreaks =>
      SilentlySettable(this, SettingsRegistry.ttToastBreaks);
  SilentlySettable<bool> get statsForNerds =>
      SilentlySettable(this, SettingsRegistry.statsForNerds);
  SilentlySettable<bool> get developerOptsEnabled =>
      SilentlySettable(this, SettingsRegistry.developerOptsEnabled);
  SilentlySettable<ThemeBrightness> get themeBrightness =>
      SilentlySettable(this, SettingsRegistry.themeBrightness);
  SilentlySettable<bool> get ttToastSubstitution =>
      SilentlySettable(this, SettingsRegistry.ttToastSubstitution);
  SilentlySettable<bool> get ttToastABTimetable =>
      SilentlySettable(this, SettingsRegistry.ttToastABTimetable);
  SilentlySettable<bool> get wearOsSupport =>
      SilentlySettable(this, SettingsRegistry.wearOsSupport);
  SilentlySettable<TitleFont> get titleFont =>
      SilentlySettable(this, SettingsRegistry.titleFont);
  SilentlySettable<double> get titleWeight =>
      SilentlySettable(this, SettingsRegistry.titleWeight);
  SilentlySettable<TitleCapitalization> get titleCapitalization =>
      SilentlySettable(this, SettingsRegistry.titleCapitalization);
  SilentlySettable<String> get selectedThemeId =>
      SilentlySettable(this, SettingsRegistry.selectedThemeId);
  SilentlySettable<String> get selectedCoreThemeId =>
      SilentlySettable(this, SettingsRegistry.selectedCoreThemeId);
  SilentlySettable<String> get selectedGradeThemeId =>
      SilentlySettable(this, SettingsRegistry.selectedGradeThemeId);
  SilentlySettable<bool> get mockBackendEnabled =>
      SilentlySettable(this, SettingsRegistry.mockBackendEnabled);
  SilentlySettable<String> get mockBackendUrl =>
      SilentlySettable(this, SettingsRegistry.mockBackendUrl);
  SilentlySettable<String> get lastSeen =>
      SilentlySettable(this, SettingsRegistry.lastSeen);
  SilentlySettable<bool> get surpriseGrades =>
      SilentlySettable(this, SettingsRegistry.surpriseGrades);
  SilentlySettable<bool> get seasonalAppIcons =>
      SilentlySettable(this, SettingsRegistry.seasonalAppIcons);
  SilentlySettable<bool> get uwuMode =>
      SilentlySettable(this, SettingsRegistry.uwuMode);
  SilentlySettable<bool> get notifyAll =>
      SilentlySettable(this, SettingsRegistry.notifyAll);
  SilentlySettable<bool> get notifyGrades =>
      SilentlySettable(this, SettingsRegistry.notifyGrades);
  SilentlySettable<bool> get notifyHomeworkTests =>
      SilentlySettable(this, SettingsRegistry.notifyHomeworkTests);
  SilentlySettable<bool> get notifyAbsences =>
      SilentlySettable(this, SettingsRegistry.notifyAbsences);
  SilentlySettable<bool> get notifyLessons =>
      SilentlySettable(this, SettingsRegistry.notifyLessons);
  SilentlySettable<bool> get notifyMessages =>
      SilentlySettable(this, SettingsRegistry.notifyMessages);
  SilentlySettable<String> get notifyMutedSubjects =>
      SilentlySettable(this, SettingsRegistry.notifyMutedSubjects);
  SilentlySettable<NotifyWakeupInterval> get notifyWakeupInterval =>
      SilentlySettable(this, SettingsRegistry.notifyWakeupInterval);
  SilentlySettable<bool> get fcmDebugNotifyOnMessage =>
      SilentlySettable(this, SettingsRegistry.fcmDebugNotifyOnMessage);
  SilentlySettable<NotificationDeliveryMethod> get notificationDeliveryMethod =>
      SilentlySettable(this, SettingsRegistry.notificationDeliveryMethod);
  SilentlySettable<bool> get lessonCacheKeyMigrationDone =>
      SilentlySettable(this, SettingsRegistry.lessonCacheKeyMigrationDone);
  SilentlySettable<bool> get progressNotificationEnabled =>
      SilentlySettable(this, SettingsRegistry.progressNotificationEnabled);
  SilentlySettable<String> get customGradeColor5 =>
      SilentlySettable(this, SettingsRegistry.customGradeColor5);
  SilentlySettable<String> get customGradeColor4 =>
      SilentlySettable(this, SettingsRegistry.customGradeColor4);
  SilentlySettable<String> get customGradeColor3 =>
      SilentlySettable(this, SettingsRegistry.customGradeColor3);
  SilentlySettable<String> get customGradeColor2 =>
      SilentlySettable(this, SettingsRegistry.customGradeColor2);
  SilentlySettable<String> get customGradeColor1 =>
      SilentlySettable(this, SettingsRegistry.customGradeColor1);
  SilentlySettable<String> get customAccentColorLight =>
      SilentlySettable(this, SettingsRegistry.customAccentColorLight);
  SilentlySettable<String> get customAccentColorDark =>
      SilentlySettable(this, SettingsRegistry.customAccentColorDark);
  SilentlySettable<String> get customBackgroundColorLight =>
      SilentlySettable(this, SettingsRegistry.customBackgroundColorLight);
  SilentlySettable<String> get customBackgroundColorDark =>
      SilentlySettable(this, SettingsRegistry.customBackgroundColorDark);
  SilentlySettable<String> get customCardColorLight =>
      SilentlySettable(this, SettingsRegistry.customCardColorLight);
  SilentlySettable<String> get customCardColorDark =>
      SilentlySettable(this, SettingsRegistry.customCardColorDark);
  SilentlySettable<String> get customButtonColorLight =>
      SilentlySettable(this, SettingsRegistry.customButtonColorLight);
  SilentlySettable<String> get customButtonColorDark =>
      SilentlySettable(this, SettingsRegistry.customButtonColorDark);
  SilentlySettable<String> get customSecondaryColorLight =>
      SilentlySettable(this, SettingsRegistry.customSecondaryColorLight);
  SilentlySettable<String> get customSecondaryColorDark =>
      SilentlySettable(this, SettingsRegistry.customSecondaryColorDark);
  SilentlySettable<String> get customTextColorLight =>
      SilentlySettable(this, SettingsRegistry.customTextColorLight);
  SilentlySettable<String> get customTextColorDark =>
      SilentlySettable(this, SettingsRegistry.customTextColorDark);
  SilentlySettable<String> get customTextSecondaryColorLight =>
      SilentlySettable(this, SettingsRegistry.customTextSecondaryColorLight);
  SilentlySettable<String> get customTextSecondaryColorDark =>
      SilentlySettable(this, SettingsRegistry.customTextSecondaryColorDark);
  SilentlySettable<String> get customTextTertiaryColorLight =>
      SilentlySettable(this, SettingsRegistry.customTextTertiaryColorLight);
  SilentlySettable<String> get customTextTertiaryColorDark =>
      SilentlySettable(this, SettingsRegistry.customTextTertiaryColorDark);
  SilentlySettable<String> get customShadowColorLight =>
      SilentlySettable(this, SettingsRegistry.customShadowColorLight);
  SilentlySettable<String> get customShadowColorDark =>
      SilentlySettable(this, SettingsRegistry.customShadowColorDark);
  SilentlySettable<String> get customSuccessColorLight =>
      SilentlySettable(this, SettingsRegistry.customSuccessColorLight);
  SilentlySettable<String> get customSuccessColorDark =>
      SilentlySettable(this, SettingsRegistry.customSuccessColorDark);
  SilentlySettable<String> get customWarningAccentColorLight =>
      SilentlySettable(this, SettingsRegistry.customWarningAccentColorLight);
  SilentlySettable<String> get customWarningAccentColorDark =>
      SilentlySettable(this, SettingsRegistry.customWarningAccentColorDark);
  SilentlySettable<String> get customWarningTextColorLight =>
      SilentlySettable(this, SettingsRegistry.customWarningTextColorLight);
  SilentlySettable<String> get customWarningTextColorDark =>
      SilentlySettable(this, SettingsRegistry.customWarningTextColorDark);
  SilentlySettable<String> get customWarningCardColorLight =>
      SilentlySettable(this, SettingsRegistry.customWarningCardColorLight);
  SilentlySettable<String> get customWarningCardColorDark =>
      SilentlySettable(this, SettingsRegistry.customWarningCardColorDark);
  SilentlySettable<String> get customErrorAccentColorLight =>
      SilentlySettable(this, SettingsRegistry.customErrorAccentColorLight);
  SilentlySettable<String> get customErrorAccentColorDark =>
      SilentlySettable(this, SettingsRegistry.customErrorAccentColorDark);
  SilentlySettable<String> get customErrorTextColorLight =>
      SilentlySettable(this, SettingsRegistry.customErrorTextColorLight);
  SilentlySettable<String> get customErrorTextColorDark =>
      SilentlySettable(this, SettingsRegistry.customErrorTextColorDark);
  SilentlySettable<String> get customErrorCardColorLight =>
      SilentlySettable(this, SettingsRegistry.customErrorCardColorLight);
  SilentlySettable<String> get customErrorCardColorDark =>
      SilentlySettable(this, SettingsRegistry.customErrorCardColorDark);
  SilentlySettable<String> get customBackgroundGradientLight =>
      SilentlySettable(this, SettingsRegistry.customBackgroundGradientLight);
  SilentlySettable<String> get customBackgroundGradientDark =>
      SilentlySettable(this, SettingsRegistry.customBackgroundGradientDark);
}
