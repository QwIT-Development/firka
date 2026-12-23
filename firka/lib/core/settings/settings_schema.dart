import "setting.dart";
import "settings_repository.dart";

part "settings_schema.gen.dart";

enum AppLanguage { auto, hu, en, de }

enum ThemeBrightness { auto, light, dark }

enum TitleFont {
  montserrat,
  monoton,
  pirataOne,
  justMeAgainDownHere,
  figtree,
  firaCode,
  vollkorn,
}

enum TitleCapitalization { lower, normal, upper }

/// How often the background wakeup push (that triggers a silent data refresh
/// + local notification) should fire. Backed by FCM topics `wakeup-hourly`/
/// `wakeup-2hourly` sent by the `fcm-notifier` backend service.
enum NotifyWakeupInterval { hourly, twoHourly }

enum NotificationDeliveryMethod { auto, fcm, alarm }

/// Which field of a synced calendar event gets the lesson's room
enum CalendarSyncLocation { location, description }

enum CalendarSyncCancelled { delete, freePeriod }

enum GradeBackupInterval { monthly, semester, yearEnd }

abstract class SettingsSchema {
  @DoubleSetting(id: 1001, defaultValue: 0, min: 0, max: 120)
  double get bellDelay;

  @DoubleSetting(id: 1002, defaultValue: 0.5, min: 0.1, max: 0.99, precision: 2)
  double get rounding1;

  @DoubleSetting(id: 1003, defaultValue: 0.5, min: 0.1, max: 0.99, precision: 2)
  double get rounding2;

  @DoubleSetting(id: 1004, defaultValue: 0.5, min: 0.1, max: 0.99, precision: 2)
  double get rounding3;

  @DoubleSetting(id: 1005, defaultValue: 0.5, min: 0.1, max: 0.99, precision: 2)
  double get rounding4;

  @BoolSetting(id: 1006, defaultValue: true)
  bool get classAvgOnGraph;

  @BoolSetting(id: 1007, defaultValue: false)
  bool get leftHandedMode;

  @EnumSetting(
    id: 1008,
    defaultValue: AppLanguage.auto,
    values: AppLanguage.values,
  )
  AppLanguage get language;

  // SettingsAppIconPicker has always persisted under a
  // hardcoded id of 0 instead of the appIcon constant.
  @StringSetting(id: 0, defaultValue: "original")
  String get appIcon;

  @BoolSetting(id: 1010, defaultValue: true)
  bool get childProtection;

  @BoolSetting(id: 1012, defaultValue: true)
  bool get ttToastLessonNo;

  @BoolSetting(id: 1013, defaultValue: true)
  bool get ttToastTestsAndHw;

  @BoolSetting(id: 1014, defaultValue: true)
  bool get ttToastBreaks;

  @BoolSetting(id: 1015, defaultValue: false)
  bool get statsForNerds;

  @BoolSetting(id: 1016, defaultValue: false)
  bool get developerOptsEnabled;

  @EnumSetting(
    id: 1017,
    defaultValue: ThemeBrightness.auto,
    values: ThemeBrightness.values,
  )
  ThemeBrightness get themeBrightness;

  @BoolSetting(id: 1018, defaultValue: true)
  bool get ttToastSubstitution;

  @BoolSetting(id: 1023, defaultValue: true)
  bool get ttToastABTimetable;

  @BoolSetting(id: 1024, defaultValue: false)
  bool get wearOsSupport;

  // 1025 is reserved for the selected Kréta account outside SettingsRegistry.
  @EnumSetting(
    id: 1026,
    defaultValue: TitleFont.montserrat,
    values: TitleFont.values,
  )
  TitleFont get titleFont;

  @DoubleSetting(
    id: 1027,
    defaultValue: 700,
    min: 100,
    max: 900,
    precision: 0,
    step: 100,
  )
  double get titleWeight;

  @EnumSetting(
    id: 1028,
    defaultValue: TitleCapitalization.normal,
    values: TitleCapitalization.values,
  )
  TitleCapitalization get titleCapitalization;

  @StringSetting(id: 1029, defaultValue: "builtin-firka-firka")
  String get selectedThemeId;

  @StringSetting(id: 1030, defaultValue: "firka")
  String get selectedCoreThemeId;

  @StringSetting(id: 1031, defaultValue: "firka")
  String get selectedGradeThemeId;

  @BoolSetting(id: 1032, defaultValue: false)
  bool get mockBackendEnabled;

  @StringSetting(id: 1033, defaultValue: "http://10.0.0.144:8090")
  String get mockBackendUrl;

  @StringSetting(id: 1034, defaultValue: "{}")
  String get lastSeen;

  @BoolSetting(id: 1035, defaultValue: true)
  bool get surpriseGrades;

  @BoolSetting(id: 1036, defaultValue: true)
  bool get seasonalAppIcons;

  @BoolSetting(id: 1037, defaultValue: false)
  bool get uwuMode;

  @BoolSetting(id: 1038, defaultValue: true)
  bool get notifyAll;

  @BoolSetting(id: 1039, defaultValue: true)
  bool get notifyGrades;

  @BoolSetting(id: 1040, defaultValue: true)
  bool get notifyHomeworkTests;

  @BoolSetting(id: 1041, defaultValue: true)
  bool get notifyAbsences;

  @BoolSetting(id: 1042, defaultValue: true)
  bool get notifyLessons;

  @BoolSetting(id: 1043, defaultValue: true)
  bool get notifyMessages;

  @StringSetting(id: 1044, defaultValue: "[]")
  String get notifyMutedSubjects;

  /// Per subject renames, icon, rounding and notification switches, as JSON
  /// keyed by the subject's cache key, see firka_common's subject_overrides
  @StringSetting(id: 1089, defaultValue: "{}")
  String get subjectOverrides;

  /// Which pages sit in the bottom bar and which in "Több", in order, and
  /// the "Több" ones that are hidden, as JSON
  @StringSetting(id: 1090, defaultValue: "{}")
  String get navLayout;

  /// The name the app greets the user with, empty for the one from KRÉTA
  @StringSetting(id: 1091, defaultValue: "")
  String get profileNickname;

  /// The account's theme follows it to every device it is logged in on
  @BoolSetting(id: 1092, defaultValue: true)
  bool get syncAccountTheme;

  /// One short row per lesson, so the whole day fits on the screen
  @BoolSetting(id: 1093, defaultValue: false)
  bool get ttCompact;

  /// The student's own notes and tests per day, as JSON
  @StringSetting(id: 1094, defaultValue: "{}")
  String get dayNotes;

  /// The phone calendar the timetable is synced into, empty when sync is off
  @StringSetting(id: 1095, defaultValue: "")
  String get calendarSyncCalendarId;

  @EnumSetting(
    id: 1096,
    defaultValue: CalendarSyncLocation.location,
    values: CalendarSyncLocation.values,
  )
  CalendarSyncLocation get calendarSyncLocation;

  @EnumSetting(
    id: 1097,
    defaultValue: CalendarSyncCancelled.delete,
    values: CalendarSyncCancelled.values,
  )
  CalendarSyncCancelled get calendarSyncCancelled;

  @BoolSetting(id: 1098, defaultValue: true)
  bool get calendarSyncMarkTests;

  @BoolSetting(id: 1099, defaultValue: true)
  bool get calendarSyncTopic;

  @BoolSetting(id: 1100, defaultValue: true)
  bool get calendarSyncTeacher;

  @BoolSetting(id: 1101, defaultValue: true)
  bool get calendarSyncRenames;

  /// Keeps the grades on the phone on a schedule, so they outlive Kréta
  @BoolSetting(id: 1102, defaultValue: true)
  bool get gradeBackupAuto;

  @EnumSetting(
    id: 1103,
    defaultValue: GradeBackupInterval.semester,
    values: GradeBackupInterval.values,
  )
  GradeBackupInterval get gradeBackupInterval;

  @BoolSetting(id: 1104, defaultValue: true)
  bool get gradeBackupHalfYear;

  /// Mid-year grades too, not only the semester and year-end ones
  @BoolSetting(id: 1105, defaultValue: true)
  bool get gradeBackupAll;

  /// The home greeting, with {name} for the student's name. Empty keeps the
  /// time-of-day greeting
  @StringSetting(id: 1106, defaultValue: "")
  String get welcomeTitle;

  @EnumSetting(
    id: 1045,
    defaultValue: NotifyWakeupInterval.hourly,
    values: NotifyWakeupInterval.values,
  )
  NotifyWakeupInterval get notifyWakeupInterval;

  /// random secret that never leaves the phone; the notification backend
  /// gets an HMAC of the KRÉTA id with it instead of the id itself
  @StringSetting(id: 1107, defaultValue: "")
  String get notificationIdKey;

  /// JSON list of the news ids already shown in a popup. Empty until the
  /// first fetch, which marks the news from before then as seen
  @StringSetting(id: 1108, defaultValue: "")
  String get newsSeen;

  /// The last fetched news as JSON, so the list opens offline too
  @StringSetting(id: 1109, defaultValue: "[]")
  String get newsCache;

  /// The news tile in "Több", hidden like any other tile there
  @BoolSetting(id: 1110, defaultValue: false)
  bool get newsTileHidden;

  /// Random id for the usage statistics, made on the phone and never tied to
  /// the Kréta account. Replaced after 13 months
  @StringSetting(id: 1111, defaultValue: "")
  String get installId;

  /// When [installId] was made, as an ISO date
  @StringSetting(id: 1112, defaultValue: "")
  String get installIdCreated;

  /// Sends the anonymous usage statistics. Turning it off also asks the
  /// server to delete what it has for [installId]
  @BoolSetting(id: 1113, defaultValue: true)
  bool get usageStats;

  /// When the privacy policy was last accepted, by logging in or with the
  /// accept button of a news popup, as ISO time. Nothing is sent for the
  /// statistics while it is older than the policy
  @StringSetting(id: 1115, defaultValue: "")
  String get privacyAcceptedAt;

  /// The effective date of the privacy policy, as last read from the website
  @StringSetting(id: 1116, defaultValue: "")
  String get privacyVersion;

  /// A logout's push unsubscribe that hasn't gone through yet, offline for
  /// example. Retried at every start until it works or someone logs in
  @BoolSetting(id: 1117, defaultValue: false)
  bool get fcmUnsubscribePending;

  /// Hides the student's and everyone else's names, the school and the
  /// personal data, for showing the app on a screen or in screenshots
  @BoolSetting(id: 1118, defaultValue: false)
  bool get demoMode;

  @BoolSetting(id: 1046, defaultValue: false)
  bool get fcmDebugNotifyOnMessage;

  @EnumSetting(
    id: 1047,
    defaultValue: NotificationDeliveryMethod.auto,
    values: NotificationDeliveryMethod.values,
  )
  NotificationDeliveryMethod get notificationDeliveryMethod;

  // Gates a one-time lesson cache wipe to drop rows keyed under the old,
  // colliding cacheKey scheme (see LessonCacheModel.cacheKey history).
  @BoolSetting(id: 1048, defaultValue: false)
  bool get lessonCacheKeyMigrationDone;

  // Gates a one-time pass filling the backend-neutral cache fields (lesson
  // kind, grade value kind, ...) of rows cached before backends existed.
  @BoolSetting(id: 1119, defaultValue: false)
  bool get backendNeutralMigrationDone;

  /// Epoch ms of the last successful plugin update check, as text; there is
  /// no integer setting
  @StringSetting(id: 1120, defaultValue: "")
  String get pluginUpdateCheckedAt;

  /// The highest update index sequence seen; a lower one is a rollback
  @StringSetting(id: 1121, defaultValue: "0")
  String get pluginIndexSequence;

  @BoolSetting(id: 1049, defaultValue: false)
  bool get progressNotificationEnabled;

  // Custom grade colors stored as 0xAARRGGBB hex strings.
  // Defaults match the firka grade theme.
  @StringSetting(id: 1050, defaultValue: "0xFF22CCAD")
  String get customGradeColor5;

  @StringSetting(id: 1051, defaultValue: "0xFF92EA3B")
  String get customGradeColor4;

  @StringSetting(id: 1052, defaultValue: "0xFFF9CF00")
  String get customGradeColor3;

  @StringSetting(id: 1053, defaultValue: "0xFFFFA046")
  String get customGradeColor2;

  @StringSetting(id: 1054, defaultValue: "0xFFFF54A1")
  String get customGradeColor1;

  // Custom theme colors stored as 0xAARRGGBB hex strings.
  // Defaults match the firka core theme.
  @StringSetting(id: 1055, defaultValue: "0xFFA7DC22")
  String get customAccentColorLight;

  @StringSetting(id: 1056, defaultValue: "0xFFA7DC22")
  String get customAccentColorDark;

  @StringSetting(id: 1057, defaultValue: "0xFFFAFFF0")
  String get customBackgroundColorLight;

  @StringSetting(id: 1058, defaultValue: "0xFF0D1202")
  String get customBackgroundColorDark;

  @StringSetting(id: 1059, defaultValue: "0xFFF3FBDE")
  String get customCardColorLight;

  @StringSetting(id: 1060, defaultValue: "0xFF141905")
  String get customCardColorDark;

  @StringSetting(id: 1061, defaultValue: "0xFFFEFFFD")
  String get customButtonColorLight;

  @StringSetting(id: 1062, defaultValue: "0xFF20290B")
  String get customButtonColorDark;

  @StringSetting(id: 1063, defaultValue: "0xFF6E8F1B")
  String get customSecondaryColorLight;

  @StringSetting(id: 1064, defaultValue: "0xFFCBEE71")
  String get customSecondaryColorDark;

  @StringSetting(id: 1065, defaultValue: "0xFF394C0A")
  String get customTextColorLight;

  @StringSetting(id: 1066, defaultValue: "0xFFEAF7CC")
  String get customTextColorDark;

  @StringSetting(id: 1067, defaultValue: "0xCC394C0A")
  String get customTextSecondaryColorLight;

  @StringSetting(id: 1068, defaultValue: "0xB3EAF7CC")
  String get customTextSecondaryColorDark;

  @StringSetting(id: 1069, defaultValue: "0x80394C0A")
  String get customTextTertiaryColorLight;

  @StringSetting(id: 1070, defaultValue: "0x80EAF7CC")
  String get customTextTertiaryColorDark;

  @StringSetting(id: 1071, defaultValue: "0x33647E22")
  String get customShadowColorLight;

  @StringSetting(id: 1072, defaultValue: "0x26CBEE71")
  String get customShadowColorDark;

  @StringSetting(id: 1073, defaultValue: "0xFF92EA3B")
  String get customSuccessColorLight;

  @StringSetting(id: 1074, defaultValue: "0xFF92EA3B")
  String get customSuccessColorDark;

  @StringSetting(id: 1075, defaultValue: "0xFFFFA046")
  String get customWarningAccentColorLight;

  @StringSetting(id: 1076, defaultValue: "0xFFFFA046")
  String get customWarningAccentColorDark;

  @StringSetting(id: 1077, defaultValue: "0xFF8F531B")
  String get customWarningTextColorLight;

  @StringSetting(id: 1078, defaultValue: "0xFFF0B37A")
  String get customWarningTextColorDark;

  @StringSetting(id: 1079, defaultValue: "0xFFFAEBDC")
  String get customWarningCardColorLight;

  @StringSetting(id: 1080, defaultValue: "0xFF201203")
  String get customWarningCardColorDark;

  @StringSetting(id: 1081, defaultValue: "0xFFFF54A1")
  String get customErrorAccentColorLight;

  @StringSetting(id: 1082, defaultValue: "0xFFFF54A1")
  String get customErrorAccentColorDark;

  @StringSetting(id: 1083, defaultValue: "0xFF8F1B4F")
  String get customErrorTextColorLight;

  @StringSetting(id: 1084, defaultValue: "0xFFF59EC5")
  String get customErrorTextColorDark;

  @StringSetting(id: 1085, defaultValue: "0xFFFADCE9")
  String get customErrorCardColorLight;

  @StringSetting(id: 1086, defaultValue: "0xFF1E030F")
  String get customErrorCardColorDark;

  @StringSetting(id: 1087, defaultValue: "[\"0xFFFAFFF0\",\"0xFFE8F7C8\"]")
  String get customBackgroundGradientLight;

  @StringSetting(id: 1088, defaultValue: "[\"0xFF0D1202\",\"0xFF1A2405\"]")
  String get customBackgroundGradientDark;
}
