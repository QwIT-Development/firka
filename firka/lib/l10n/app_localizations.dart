import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_hu.dart';
import 'app_localizations_pl.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('hu'),
    Locale('pl')
  ];

  /// No description provided for @restart_title.
  ///
  /// In hu, this message translates to:
  /// **'Alkalmazás újraindítása'**
  String get restart_title;

  /// No description provided for @restart_body.
  ///
  /// In hu, this message translates to:
  /// **'Kattints ide az alkalmazás megnyitásához.'**
  String get restart_body;

  /// No description provided for @loginBtn.
  ///
  /// In hu, this message translates to:
  /// **'Bejelentkezés E-Kréta fiókkal'**
  String get loginBtn;

  /// No description provided for @privacyLabel.
  ///
  /// In hu, this message translates to:
  /// **'Adatvédelmi tájékoztató'**
  String get privacyLabel;

  /// No description provided for @title1.
  ///
  /// In hu, this message translates to:
  /// **'Egy pillantásra tudhatsz mindent'**
  String get title1;

  /// No description provided for @subtitle1.
  ///
  /// In hu, this message translates to:
  /// **'A főoldal tetején hasznos információkat láthatsz a napodról.'**
  String get subtitle1;

  /// No description provided for @title2.
  ///
  /// In hu, this message translates to:
  /// **'A tantárgyaid kényelmesen elférnek itt'**
  String get title2;

  /// No description provided for @subtitle2.
  ///
  /// In hu, this message translates to:
  /// **'Láss statisztikákat, közelgő számonkéréseket, és akár a régebbi tanéves jegyeidet is.'**
  String get subtitle2;

  /// No description provided for @title3.
  ///
  /// In hu, this message translates to:
  /// **'Személyre szabható órarend'**
  String get title3;

  /// No description provided for @subtitle3.
  ///
  /// In hu, this message translates to:
  /// **'Válaszd ki, mit szeretnél látni az órarend oldalon, kapcsold ki vagy be a számonkéréseket, házi feladatokat, szüneteket és lyukas órákat is.'**
  String get subtitle3;

  /// No description provided for @title4.
  ///
  /// In hu, this message translates to:
  /// **'Sok extra dolog, amit a Krétában sosem fogsz megtalálni'**
  String get title4;

  /// No description provided for @subtitle4.
  ///
  /// In hu, this message translates to:
  /// **''**
  String get subtitle4;

  /// No description provided for @yesterday.
  ///
  /// In hu, this message translates to:
  /// **'Tegnap'**
  String get yesterday;

  /// No description provided for @today.
  ///
  /// In hu, this message translates to:
  /// **'Ma'**
  String get today;

  /// No description provided for @runningInDomainBrowser.
  ///
  /// In hu, this message translates to:
  /// **'Doméjn böngésző'**
  String get runningInDomainBrowser;

  /// No description provided for @tomorrow.
  ///
  /// In hu, this message translates to:
  /// **'Holnap'**
  String get tomorrow;

  /// No description provided for @debug_screen.
  ///
  /// In hu, this message translates to:
  /// **'Fejlesztői menü'**
  String get debug_screen;

  /// No description provided for @settings_screen.
  ///
  /// In hu, this message translates to:
  /// **'Beállítások'**
  String get settings_screen;

  /// No description provided for @home.
  ///
  /// In hu, this message translates to:
  /// **'Kezdőlap'**
  String get home;

  /// No description provided for @grades.
  ///
  /// In hu, this message translates to:
  /// **'Jegyek'**
  String get grades;

  /// No description provided for @timetable.
  ///
  /// In hu, this message translates to:
  /// **'Órarend'**
  String get timetable;

  /// No description provided for @other.
  ///
  /// In hu, this message translates to:
  /// **'Több'**
  String get other;

  /// No description provided for @refreshing.
  ///
  /// In hu, this message translates to:
  /// **'Adatok frissítése...'**
  String get refreshing;

  /// No description provided for @reauth.
  ///
  /// In hu, this message translates to:
  /// **'Bejelentkezés szükséges'**
  String get reauth;

  /// No description provided for @api_error.
  ///
  /// In hu, this message translates to:
  /// **'Kréta API hiba'**
  String get api_error;

  /// No description provided for @pairing.
  ///
  /// In hu, this message translates to:
  /// **'Óra párosítása'**
  String get pairing;

  /// No description provided for @pairing_description.
  ///
  /// In hu, this message translates to:
  /// **'Szeretnéd ezt az órát párosítani a Firka appal?\nPárosítás láthatod az órarendet, és a legújabb jegyeidet, számonkéréseidet, és a feladataidat.'**
  String get pairing_description;

  /// No description provided for @cancel.
  ///
  /// In hu, this message translates to:
  /// **'Mégse'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In hu, this message translates to:
  /// **'Mentés'**
  String get save;

  /// No description provided for @okay.
  ///
  /// In hu, this message translates to:
  /// **'Rendben'**
  String get okay;

  /// No description provided for @pair.
  ///
  /// In hu, this message translates to:
  /// **'Párosítás'**
  String get pair;

  /// No description provided for @beta_title.
  ///
  /// In hu, this message translates to:
  /// **'Firka - Publikus béta'**
  String get beta_title;

  /// No description provided for @beta_body.
  ///
  /// In hu, this message translates to:
  /// **'Az alkalmazás fejlesztés alatt áll; egyes funkciók hibásan működhetnek, nem működnek, vagy még nem készültek el.'**
  String get beta_body;

  /// No description provided for @good_morning.
  ///
  /// In hu, this message translates to:
  /// **'Jó reggelt, {p}!'**
  String good_morning(String p);

  /// No description provided for @happy_birthday.
  ///
  /// In hu, this message translates to:
  /// **'Boldog születésnapot, {p}!'**
  String happy_birthday(String p);

  /// No description provided for @good_day.
  ///
  /// In hu, this message translates to:
  /// **'Szép napot, {p}!'**
  String good_day(String p);

  /// No description provided for @n_left_subtitle.
  ///
  /// In hu, this message translates to:
  /// **'Tarts ki, már csak {n} óra!'**
  String n_left_subtitle(num n);

  /// No description provided for @suffering_almost_over_subtitle.
  ///
  /// In hu, this message translates to:
  /// **'Mindjárt szabad vagy. Figyelj oda a tanárra.'**
  String get suffering_almost_over_subtitle;

  /// No description provided for @school_ending.
  ///
  /// In hu, this message translates to:
  /// **'Izgulsz, {p}?'**
  String school_ending(String p);

  /// No description provided for @tomorrow_subtitle.
  ///
  /// In hu, this message translates to:
  /// **'Itt a holnapi napod.'**
  String get tomorrow_subtitle;

  /// No description provided for @good_afternoon.
  ///
  /// In hu, this message translates to:
  /// **'Szép délutánt, {p}!'**
  String good_afternoon(String p);

  /// No description provided for @good_night.
  ///
  /// In hu, this message translates to:
  /// **'Szép estét, {p}!'**
  String good_night(String p);

  /// No description provided for @tests_tomorrow.
  ///
  /// In hu, this message translates to:
  /// **'{tests} dolgozatod lesz'**
  String tests_tomorrow(String tests);

  /// No description provided for @no_tests_tomorrow.
  ///
  /// In hu, this message translates to:
  /// **'Holnap nincs dolgozatod'**
  String get no_tests_tomorrow;

  /// No description provided for @get_ready.
  ///
  /// In hu, this message translates to:
  /// **'Pihend ki magad, és készülj fel'**
  String get get_ready;

  /// No description provided for @homework.
  ///
  /// In hu, this message translates to:
  /// **'Házi feladat'**
  String get homework;

  /// No description provided for @mark_as_done.
  ///
  /// In hu, this message translates to:
  /// **'Megjelölés befejezettként'**
  String get mark_as_done;

  /// No description provided for @mark_as_not_done.
  ///
  /// In hu, this message translates to:
  /// **'Megjelölés befejezetlenként'**
  String get mark_as_not_done;

  /// No description provided for @starting_soon.
  ///
  /// In hu, this message translates to:
  /// **'Hamarosan kezdődik az első órád!'**
  String get starting_soon;

  /// No description provided for @lesson_free_after.
  ///
  /// In hu, this message translates to:
  /// **'és szabad vagy'**
  String get lesson_free_after;

  /// No description provided for @starting_hour.
  ///
  /// In hu, this message translates to:
  /// **'óra'**
  String get starting_hour;

  /// No description provided for @starting_hour_plural.
  ///
  /// In hu, this message translates to:
  /// **'óra'**
  String get starting_hour_plural;

  /// No description provided for @starting_min.
  ///
  /// In hu, this message translates to:
  /// **'perc'**
  String get starting_min;

  /// No description provided for @starting_min_plural.
  ///
  /// In hu, this message translates to:
  /// **'perc'**
  String get starting_min_plural;

  /// No description provided for @starting_sec.
  ///
  /// In hu, this message translates to:
  /// **'másodperc'**
  String get starting_sec;

  /// No description provided for @starting_sec_plural.
  ///
  /// In hu, this message translates to:
  /// **'másodperc'**
  String get starting_sec_plural;

  /// No description provided for @subjects.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgyak'**
  String get subjects;

  /// No description provided for @your_subjects.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgyaid'**
  String get your_subjects;

  /// No description provided for @data.
  ///
  /// In hu, this message translates to:
  /// **'Adatok'**
  String get data;

  /// No description provided for @subject_avg.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgyi átlag'**
  String get subject_avg;

  /// No description provided for @subject_avg_rounded.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgyi átlag kerekítés után'**
  String get subject_avg_rounded;

  /// No description provided for @class_avg.
  ///
  /// In hu, this message translates to:
  /// **'Osztályátlag'**
  String get class_avg;

  /// No description provided for @class_n.
  ///
  /// In hu, this message translates to:
  /// **'Heti óraszám'**
  String get class_n;

  /// No description provided for @grade_teacherName.
  ///
  /// In hu, this message translates to:
  /// **'Tanár neve: '**
  String get grade_teacherName;

  /// No description provided for @grade_strValue.
  ///
  /// In hu, this message translates to:
  /// **'Szöveges értékelés: '**
  String get grade_strValue;

  /// No description provided for @no_grades.
  ///
  /// In hu, this message translates to:
  /// **'Ebből a tantárgyból még nincsen jegyed.'**
  String get no_grades;

  /// No description provided for @unknown_teacher.
  ///
  /// In hu, this message translates to:
  /// **'Ismeretlen tanár'**
  String get unknown_teacher;

  /// No description provided for @tt_settings_compact.
  ///
  /// In hu, this message translates to:
  /// **'Kompakt nézet'**
  String get tt_settings_compact;

  /// No description provided for @tt_lesson_cancelled.
  ///
  /// In hu, this message translates to:
  /// **'Elmaradt óra'**
  String get tt_lesson_cancelled;

  /// No description provided for @tt_notes.
  ///
  /// In hu, this message translates to:
  /// **'Jegyzetek'**
  String get tt_notes;

  /// No description provided for @tt_add_title.
  ///
  /// In hu, this message translates to:
  /// **'Hozzáadás az órarendedhez'**
  String get tt_add_title;

  /// No description provided for @tt_add_note.
  ///
  /// In hu, this message translates to:
  /// **'Jegyzet'**
  String get tt_add_note;

  /// No description provided for @tt_add_test.
  ///
  /// In hu, this message translates to:
  /// **'Számonkérés'**
  String get tt_add_test;

  /// No description provided for @tt_add_note_hint.
  ///
  /// In hu, this message translates to:
  /// **'Adj meg egy rövid jegyzetet...'**
  String get tt_add_note_hint;

  /// No description provided for @tt_add_test_hint.
  ///
  /// In hu, this message translates to:
  /// **'Mi lesz a számonkérés témája?'**
  String get tt_add_test_hint;

  /// No description provided for @tt_add_continue.
  ///
  /// In hu, this message translates to:
  /// **'Folytatás'**
  String get tt_add_continue;

  /// No description provided for @tt_add_pick_lesson.
  ///
  /// In hu, this message translates to:
  /// **'Melyik órán lesz?'**
  String get tt_add_pick_lesson;

  /// No description provided for @tt_add_no_lessons.
  ///
  /// In hu, this message translates to:
  /// **'Ezen a napon nincs órád, amihez számonkérést adhatnál.'**
  String get tt_add_no_lessons;

  /// No description provided for @tt_note_delete.
  ///
  /// In hu, this message translates to:
  /// **'Törlöd a jegyzetet?'**
  String get tt_note_delete;

  /// No description provided for @tt_note_delete_confirm.
  ///
  /// In hu, this message translates to:
  /// **'Törlés'**
  String get tt_note_delete_confirm;

  /// No description provided for @tt_no_classes_l1.
  ///
  /// In hu, this message translates to:
  /// **'Ezen a napon nincsenek óráid!'**
  String get tt_no_classes_l1;

  /// No description provided for @tt_no_classes_l2.
  ///
  /// In hu, this message translates to:
  /// **'Yippee!'**
  String get tt_no_classes_l2;

  /// No description provided for @tt_non_instructional_day.
  ///
  /// In hu, this message translates to:
  /// **'Tanítás nélküli munkanap'**
  String get tt_non_instructional_day;

  /// No description provided for @tt_public_holiday.
  ///
  /// In hu, this message translates to:
  /// **'Munkaszüneti nap'**
  String get tt_public_holiday;

  /// No description provided for @tt_spring_break.
  ///
  /// In hu, this message translates to:
  /// **'Tavaszi szünet'**
  String get tt_spring_break;

  /// No description provided for @tt_winter_break.
  ///
  /// In hu, this message translates to:
  /// **'Téli szünet'**
  String get tt_winter_break;

  /// No description provided for @tt_autumn_break.
  ///
  /// In hu, this message translates to:
  /// **'Őszi szünet'**
  String get tt_autumn_break;

  /// No description provided for @tt_instructional_day.
  ///
  /// In hu, this message translates to:
  /// **'Tanítási nap'**
  String get tt_instructional_day;

  /// No description provided for @tt_first_semester_end.
  ///
  /// In hu, this message translates to:
  /// **'Első félév vége'**
  String get tt_first_semester_end;

  /// No description provided for @tt_holiday.
  ///
  /// In hu, this message translates to:
  /// **'Ünnepnap'**
  String get tt_holiday;

  /// No description provided for @tt_rest_day.
  ///
  /// In hu, this message translates to:
  /// **'Pihenőnap'**
  String get tt_rest_day;

  /// No description provided for @tt_first_instructional_day.
  ///
  /// In hu, this message translates to:
  /// **'Első tanítási nap'**
  String get tt_first_instructional_day;

  /// No description provided for @tt_last_instructional_day.
  ///
  /// In hu, this message translates to:
  /// **'Utolsó tanítási nap'**
  String get tt_last_instructional_day;

  /// No description provided for @tt_last_instructional_day_graduates.
  ///
  /// In hu, this message translates to:
  /// **'Utolsó tanítási nap a végzős évfolyamokon'**
  String get tt_last_instructional_day_graduates;

  /// No description provided for @tt_full_day_trip.
  ///
  /// In hu, this message translates to:
  /// **'Egész napos kirándulás'**
  String get tt_full_day_trip;

  /// No description provided for @tt_quarter_end.
  ///
  /// In hu, this message translates to:
  /// **'negyedév vége'**
  String get tt_quarter_end;

  /// No description provided for @tt_added.
  ///
  /// In hu, this message translates to:
  /// **'Létrehozva: '**
  String get tt_added;

  /// No description provided for @class_dismissed.
  ///
  /// In hu, this message translates to:
  /// **'Elmaradt óra'**
  String get class_dismissed;

  /// No description provided for @catalog_lesson_btn.
  ///
  /// In hu, this message translates to:
  /// **'Óra naplózása'**
  String get catalog_lesson_btn;

  /// No description provided for @catalog_lesson_title.
  ///
  /// In hu, this message translates to:
  /// **'Óra naplózása'**
  String get catalog_lesson_title;

  /// No description provided for @catalog_lesson_topic_hint.
  ///
  /// In hu, this message translates to:
  /// **'Az óra témája'**
  String get catalog_lesson_topic_hint;

  /// No description provided for @catalog_lesson_submit_btn.
  ///
  /// In hu, this message translates to:
  /// **'Mentés'**
  String get catalog_lesson_submit_btn;

  /// No description provided for @class_substitution.
  ///
  /// In hu, this message translates to:
  /// **'Helyettesítés'**
  String get class_substitution;

  /// No description provided for @lesson_subject.
  ///
  /// In hu, this message translates to:
  /// **'Az óra tárgya'**
  String get lesson_subject;

  /// No description provided for @view_subject_btn.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgy megtekintése'**
  String get view_subject_btn;

  /// No description provided for @view_lesson_btn.
  ///
  /// In hu, this message translates to:
  /// **'Óra megtekintése'**
  String get view_lesson_btn;

  /// No description provided for @view_day_btn.
  ///
  /// In hu, this message translates to:
  /// **'Nap megtekintése'**
  String get view_day_btn;

  /// No description provided for @date.
  ///
  /// In hu, this message translates to:
  /// **'Időpont'**
  String get date;

  /// No description provided for @tt_settings_toast.
  ///
  /// In hu, this message translates to:
  /// **'Órarend beállításai'**
  String get tt_settings_toast;

  /// No description provided for @tt_settings_toast_lesson_nos.
  ///
  /// In hu, this message translates to:
  /// **'Óraszámok'**
  String get tt_settings_toast_lesson_nos;

  /// No description provided for @tt_settings_toast_lesson_tests.
  ///
  /// In hu, this message translates to:
  /// **'Számonkérések & egyéb'**
  String get tt_settings_toast_lesson_tests;

  /// No description provided for @tt_settings_toast_lesson_breaks.
  ///
  /// In hu, this message translates to:
  /// **'Szünetek'**
  String get tt_settings_toast_lesson_breaks;

  /// No description provided for @tt_settings_toast_lesson_substitution.
  ///
  /// In hu, this message translates to:
  /// **'Helyettesítések'**
  String get tt_settings_toast_lesson_substitution;

  /// No description provided for @tt_settings_toast_lesson_ab_timetable.
  ///
  /// In hu, this message translates to:
  /// **'Kéthetes órarend'**
  String get tt_settings_toast_lesson_ab_timetable;

  /// No description provided for @a_week.
  ///
  /// In hu, this message translates to:
  /// **'A hét'**
  String get a_week;

  /// No description provided for @b_week.
  ///
  /// In hu, this message translates to:
  /// **'B hét'**
  String get b_week;

  /// No description provided for @stats_date.
  ///
  /// In hu, this message translates to:
  /// **'Dátum'**
  String get stats_date;

  /// No description provided for @stats_created_at.
  ///
  /// In hu, this message translates to:
  /// **'Létrehozva'**
  String get stats_created_at;

  /// No description provided for @stats_last_mod.
  ///
  /// In hu, this message translates to:
  /// **'Utoljára módosítva'**
  String get stats_last_mod;

  /// No description provided for @s_developer.
  ///
  /// In hu, this message translates to:
  /// **'Fejlesztői beállítások'**
  String get s_developer;

  /// No description provided for @s_stats_for_nerds.
  ///
  /// In hu, this message translates to:
  /// **'Extra információ mutatása'**
  String get s_stats_for_nerds;

  /// No description provided for @s_beta_warning.
  ///
  /// In hu, this message translates to:
  /// **'Béta figyelmeztetés'**
  String get s_beta_warning;

  /// No description provided for @s_settings.
  ///
  /// In hu, this message translates to:
  /// **'Beállítások'**
  String get s_settings;

  /// No description provided for @s_a.
  ///
  /// In hu, this message translates to:
  /// **'Alkalmazás'**
  String get s_a;

  /// No description provided for @s_ag.
  ///
  /// In hu, this message translates to:
  /// **'Általános'**
  String get s_ag;

  /// No description provided for @s_ag_bell_delay.
  ///
  /// In hu, this message translates to:
  /// **'Csengő eltolódása'**
  String get s_ag_bell_delay;

  /// No description provided for @s_ag_rounding.
  ///
  /// In hu, this message translates to:
  /// **'Alapértelmezett kerekítés'**
  String get s_ag_rounding;

  /// No description provided for @s_shortened_timetable.
  ///
  /// In hu, this message translates to:
  /// **'Rövidített órák'**
  String get s_shortened_timetable;

  /// No description provided for @s_shortened_timetable_enable.
  ///
  /// In hu, this message translates to:
  /// **'Rövidített órák engedélyezése'**
  String get s_shortened_timetable_enable;

  /// No description provided for @s_shortened_timetable_start.
  ///
  /// In hu, this message translates to:
  /// **'Kezdete'**
  String get s_shortened_timetable_start;

  /// No description provided for @s_shortened_timetable_end.
  ///
  /// In hu, this message translates to:
  /// **'Vége'**
  String get s_shortened_timetable_end;

  /// No description provided for @s_shortened_timetable_no_lessons.
  ///
  /// In hu, this message translates to:
  /// **'Nincs megjeleníthető óra a gyorsítótárban. Frissítsd az órarendet, majd próbáld újra.'**
  String get s_shortened_timetable_no_lessons;

  /// No description provided for @s_shortened_timetable_reset.
  ///
  /// In hu, this message translates to:
  /// **'Eredeti időpontok visszaállítása'**
  String get s_shortened_timetable_reset;

  /// No description provided for @s_shortened_timetable_invalid_time.
  ///
  /// In hu, this message translates to:
  /// **'A végének a kezdete után kell lennie'**
  String get s_shortened_timetable_invalid_time;

  /// No description provided for @s_shortened_timetable_lesson.
  ///
  /// In hu, this message translates to:
  /// **'{n}. óra'**
  String s_shortened_timetable_lesson(int n);

  /// No description provided for @s_customization.
  ///
  /// In hu, this message translates to:
  /// **'Személyre szabás'**
  String get s_customization;

  /// No description provided for @s_ag_r1.
  ///
  /// In hu, this message translates to:
  /// **'1 → 2'**
  String get s_ag_r1;

  /// No description provided for @s_ag_r2.
  ///
  /// In hu, this message translates to:
  /// **'2 → 3'**
  String get s_ag_r2;

  /// No description provided for @s_ag_r3.
  ///
  /// In hu, this message translates to:
  /// **'3 → 4'**
  String get s_ag_r3;

  /// No description provided for @s_ag_r4.
  ///
  /// In hu, this message translates to:
  /// **'4 → 5'**
  String get s_ag_r4;

  /// No description provided for @s_ag_class_avg_on_graph.
  ///
  /// In hu, this message translates to:
  /// **'Osztályátlag a grafikonon'**
  String get s_ag_class_avg_on_graph;

  /// No description provided for @s_ag_navbar.
  ///
  /// In hu, this message translates to:
  /// **'Navigációs sáv'**
  String get s_ag_navbar;

  /// No description provided for @s_ag_navbar_desc.
  ///
  /// In hu, this message translates to:
  /// **'Válaszd ki, mik jelenjenek meg a navigációs sávon, és rendezd el őket. A többi oldal elérhető a “több” gombon keresztül. Maximum 4 oldalt tudsz kitűzni.'**
  String get s_ag_navbar_desc;

  /// No description provided for @s_ag_navbar_home.
  ///
  /// In hu, this message translates to:
  /// **'Kezdőlap'**
  String get s_ag_navbar_home;

  /// No description provided for @s_ag_navbar_visible.
  ///
  /// In hu, this message translates to:
  /// **'Megjelenik'**
  String get s_ag_navbar_visible;

  /// No description provided for @s_ag_navbar_hidden.
  ///
  /// In hu, this message translates to:
  /// **'Elrejtve'**
  String get s_ag_navbar_hidden;

  /// No description provided for @s_ag_sync_theme.
  ///
  /// In hu, this message translates to:
  /// **'Téma szinkronizálása a fiókkal'**
  String get s_ag_sync_theme;

  /// No description provided for @s_ag_left_handed_mode.
  ///
  /// In hu, this message translates to:
  /// **'Balkezes mód'**
  String get s_ag_left_handed_mode;

  /// No description provided for @s_ag_privacy_ever_declined.
  ///
  /// In hu, this message translates to:
  /// **'Adatvédelem korábban elutasítva'**
  String get s_ag_privacy_ever_declined;

  /// No description provided for @s_ag_language_header.
  ///
  /// In hu, this message translates to:
  /// **'Nyelv'**
  String get s_ag_language_header;

  /// No description provided for @s_ag_language_auto.
  ///
  /// In hu, this message translates to:
  /// **'Automatikus'**
  String get s_ag_language_auto;

  /// No description provided for @s_ag_language_hu.
  ///
  /// In hu, this message translates to:
  /// **'Magyar'**
  String get s_ag_language_hu;

  /// No description provided for @s_ag_language_en.
  ///
  /// In hu, this message translates to:
  /// **'Angol'**
  String get s_ag_language_en;

  /// No description provided for @s_ag_language_de.
  ///
  /// In hu, this message translates to:
  /// **'Német'**
  String get s_ag_language_de;

  /// No description provided for @s_c.
  ///
  /// In hu, this message translates to:
  /// **'Személyre szabás'**
  String get s_c;

  /// No description provided for @s_c_icon_header.
  ///
  /// In hu, this message translates to:
  /// **'App ikonok'**
  String get s_c_icon_header;

  /// No description provided for @s_c_replace_icon.
  ///
  /// In hu, this message translates to:
  /// **'Ikon cseréje'**
  String get s_c_replace_icon;

  /// No description provided for @s_ci_icon_header.
  ///
  /// In hu, this message translates to:
  /// **'App ikon'**
  String get s_ci_icon_header;

  /// No description provided for @s_ci_restart_notice.
  ///
  /// In hu, this message translates to:
  /// **'Néhány indítón az új ikon csak az alkalmazás újranyitása után jelenik meg.'**
  String get s_ci_restart_notice;

  /// No description provided for @s_ci_warning_header.
  ///
  /// In hu, this message translates to:
  /// **'[!] Debug módban nem fog működni az ikon megváltoztatása'**
  String get s_ci_warning_header;

  /// No description provided for @s_ci_icon_subtitle.
  ///
  /// In hu, this message translates to:
  /// **'Válassz egy csodaszép app ikont, ha már unod a zöldet.'**
  String get s_ci_icon_subtitle;

  /// No description provided for @s_ci_icon_g1.
  ///
  /// In hu, this message translates to:
  /// **'Catboy domain'**
  String get s_ci_icon_g1;

  /// No description provided for @s_ci_icon_g2.
  ///
  /// In hu, this message translates to:
  /// **'Filctoll'**
  String get s_ci_icon_g2;

  /// No description provided for @s_ci_icon_g3.
  ///
  /// In hu, this message translates to:
  /// **'Nosztalgia'**
  String get s_ci_icon_g3;

  /// No description provided for @s_ci_icon_g4.
  ///
  /// In hu, this message translates to:
  /// **'Újragondolt'**
  String get s_ci_icon_g4;

  /// No description provided for @s_ci_icon_g5.
  ///
  /// In hu, this message translates to:
  /// **'Referencia'**
  String get s_ci_icon_g5;

  /// No description provided for @s_ci_icon_g6.
  ///
  /// In hu, this message translates to:
  /// **'Karácsonyi logó verseny 2024'**
  String get s_ci_icon_g6;

  /// No description provided for @s_ci_icon_g6_desc.
  ///
  /// In hu, this message translates to:
  /// **'@emilia6_6 által'**
  String get s_ci_icon_g6_desc;

  /// No description provided for @s_ci_icon_g7.
  ///
  /// In hu, this message translates to:
  /// **'Pride'**
  String get s_ci_icon_g7;

  /// No description provided for @s_ci_icon_g8.
  ///
  /// In hu, this message translates to:
  /// **'Pride '**
  String get s_ci_icon_g8;

  /// No description provided for @s_c_theme_header.
  ///
  /// In hu, this message translates to:
  /// **'Téma'**
  String get s_c_theme_header;

  /// No description provided for @s_c_theme_auto.
  ///
  /// In hu, this message translates to:
  /// **'Automatikus'**
  String get s_c_theme_auto;

  /// No description provided for @s_c_theme_light.
  ///
  /// In hu, this message translates to:
  /// **'Világos'**
  String get s_c_theme_light;

  /// No description provided for @s_c_theme_dark.
  ///
  /// In hu, this message translates to:
  /// **'Sötét'**
  String get s_c_theme_dark;

  /// No description provided for @s_c_tab_appearance.
  ///
  /// In hu, this message translates to:
  /// **'App kinézete'**
  String get s_c_tab_appearance;

  /// No description provided for @s_c_tab_subjects.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgyak'**
  String get s_c_tab_subjects;

  /// No description provided for @s_c_tab_fonts.
  ///
  /// In hu, this message translates to:
  /// **'Betűk'**
  String get s_c_tab_fonts;

  /// No description provided for @s_c_my_themes.
  ///
  /// In hu, this message translates to:
  /// **'Témáim'**
  String get s_c_my_themes;

  /// No description provided for @s_c_manage_subjects.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgyak kezelése'**
  String get s_c_manage_subjects;

  /// No description provided for @s_c_change_app_icon.
  ///
  /// In hu, this message translates to:
  /// **'App ikon cseréje'**
  String get s_c_change_app_icon;

  /// No description provided for @s_c_colors_header.
  ///
  /// In hu, this message translates to:
  /// **'Színek'**
  String get s_c_colors_header;

  /// No description provided for @s_c_grade_colors_header.
  ///
  /// In hu, this message translates to:
  /// **'Jegyek színei'**
  String get s_c_grade_colors_header;

  /// No description provided for @s_c_colors_theme_header.
  ///
  /// In hu, this message translates to:
  /// **'Színek & téma'**
  String get s_c_colors_theme_header;

  /// No description provided for @s_c_custom_colors.
  ///
  /// In hu, this message translates to:
  /// **'Saját színek'**
  String get s_c_custom_colors;

  /// No description provided for @s_c_slot_accent.
  ///
  /// In hu, this message translates to:
  /// **'Accent'**
  String get s_c_slot_accent;

  /// No description provided for @s_c_slot_background.
  ///
  /// In hu, this message translates to:
  /// **'Háttér'**
  String get s_c_slot_background;

  /// No description provided for @s_c_slot_cards.
  ///
  /// In hu, this message translates to:
  /// **'Kártyák'**
  String get s_c_slot_cards;

  /// No description provided for @s_c_slot_buttons.
  ///
  /// In hu, this message translates to:
  /// **'Gombok'**
  String get s_c_slot_buttons;

  /// No description provided for @s_c_mode_both.
  ///
  /// In hu, this message translates to:
  /// **'Mindkettő'**
  String get s_c_mode_both;

  /// No description provided for @s_c_slot_secondary.
  ///
  /// In hu, this message translates to:
  /// **'Másodlagos'**
  String get s_c_slot_secondary;

  /// No description provided for @s_c_slot_text.
  ///
  /// In hu, this message translates to:
  /// **'Szöveg'**
  String get s_c_slot_text;

  /// No description provided for @s_c_slot_text_secondary.
  ///
  /// In hu, this message translates to:
  /// **'Másodlagos szöveg'**
  String get s_c_slot_text_secondary;

  /// No description provided for @s_c_slot_text_tertiary.
  ///
  /// In hu, this message translates to:
  /// **'Harmadlagos szöveg'**
  String get s_c_slot_text_tertiary;

  /// No description provided for @s_c_slot_shadow.
  ///
  /// In hu, this message translates to:
  /// **'Árnyék'**
  String get s_c_slot_shadow;

  /// No description provided for @s_c_slot_success.
  ///
  /// In hu, this message translates to:
  /// **'Siker'**
  String get s_c_slot_success;

  /// No description provided for @s_c_slot_warning.
  ///
  /// In hu, this message translates to:
  /// **'Figyelmeztetés'**
  String get s_c_slot_warning;

  /// No description provided for @s_c_slot_warning_text.
  ///
  /// In hu, this message translates to:
  /// **'Figyelmeztető szöveg'**
  String get s_c_slot_warning_text;

  /// No description provided for @s_c_slot_warning_card.
  ///
  /// In hu, this message translates to:
  /// **'Figyelmeztető kártya'**
  String get s_c_slot_warning_card;

  /// No description provided for @s_c_slot_error.
  ///
  /// In hu, this message translates to:
  /// **'Hiba'**
  String get s_c_slot_error;

  /// No description provided for @s_c_slot_error_text.
  ///
  /// In hu, this message translates to:
  /// **'Hiba szöveg'**
  String get s_c_slot_error_text;

  /// No description provided for @s_c_slot_error_card.
  ///
  /// In hu, this message translates to:
  /// **'Hiba kártya'**
  String get s_c_slot_error_card;

  /// No description provided for @s_c_title_style_header.
  ///
  /// In hu, this message translates to:
  /// **'Címek stílusa'**
  String get s_c_title_style_header;

  /// No description provided for @s_c_title_weight_header.
  ///
  /// In hu, this message translates to:
  /// **'Címek vastagsága'**
  String get s_c_title_weight_header;

  /// No description provided for @s_c_title_weight_subtitle.
  ///
  /// In hu, this message translates to:
  /// **'Ezt nem mindegyik betűtípus támogatja'**
  String get s_c_title_weight_subtitle;

  /// No description provided for @s_c_title_weight_thin.
  ///
  /// In hu, this message translates to:
  /// **'Vékony'**
  String get s_c_title_weight_thin;

  /// No description provided for @s_c_title_weight_thick.
  ///
  /// In hu, this message translates to:
  /// **'Vastag'**
  String get s_c_title_weight_thick;

  /// No description provided for @s_c_capitalization_header.
  ///
  /// In hu, this message translates to:
  /// **'Kapitalizáció'**
  String get s_c_capitalization_header;

  /// No description provided for @s_c_capitalization_lower.
  ///
  /// In hu, this message translates to:
  /// **'kisbetűs'**
  String get s_c_capitalization_lower;

  /// No description provided for @s_c_capitalization_normal.
  ///
  /// In hu, this message translates to:
  /// **'Normál'**
  String get s_c_capitalization_normal;

  /// No description provided for @s_c_capitalization_upper.
  ///
  /// In hu, this message translates to:
  /// **'NAGYBETŰS'**
  String get s_c_capitalization_upper;

  /// No description provided for @s_c_change.
  ///
  /// In hu, this message translates to:
  /// **'Csere'**
  String get s_c_change;

  /// No description provided for @s_c_customize.
  ///
  /// In hu, this message translates to:
  /// **'Személyre szabás'**
  String get s_c_customize;

  /// No description provided for @s_c_themes_current.
  ///
  /// In hu, this message translates to:
  /// **'Jelenlegi'**
  String get s_c_themes_current;

  /// No description provided for @s_c_themes_own.
  ///
  /// In hu, this message translates to:
  /// **'Saját'**
  String get s_c_themes_own;

  /// No description provided for @s_c_themes_downloaded.
  ///
  /// In hu, this message translates to:
  /// **'Letöltött'**
  String get s_c_themes_downloaded;

  /// No description provided for @s_c_themes_share_current.
  ///
  /// In hu, this message translates to:
  /// **'Jelenlegi téma megosztása'**
  String get s_c_themes_share_current;

  /// No description provided for @s_c_themes_create_new.
  ///
  /// In hu, this message translates to:
  /// **'Új téma létrehozása'**
  String get s_c_themes_create_new;

  /// No description provided for @s_c_themes_import.
  ///
  /// In hu, this message translates to:
  /// **'Téma importálása'**
  String get s_c_themes_import;

  /// No description provided for @s_c_themes_use.
  ///
  /// In hu, this message translates to:
  /// **'Használat'**
  String get s_c_themes_use;

  /// No description provided for @s_c_themes_continue.
  ///
  /// In hu, this message translates to:
  /// **'Folytatás'**
  String get s_c_themes_continue;

  /// No description provided for @s_c_themes_own_label.
  ///
  /// In hu, this message translates to:
  /// **'Saját téma'**
  String get s_c_themes_own_label;

  /// No description provided for @s_c_themes_imported_label.
  ///
  /// In hu, this message translates to:
  /// **'Importált téma'**
  String get s_c_themes_imported_label;

  /// No description provided for @s_c_themes_builtin_label.
  ///
  /// In hu, this message translates to:
  /// **'Beépített téma'**
  String get s_c_themes_builtin_label;

  /// No description provided for @s_c_themes_builtin_name.
  ///
  /// In hu, this message translates to:
  /// **'Alapértelmezett'**
  String get s_c_themes_builtin_name;

  /// No description provided for @s_c_themes_create_title.
  ///
  /// In hu, this message translates to:
  /// **'Új téma létrehozása'**
  String get s_c_themes_create_title;

  /// No description provided for @s_c_themes_create_subtitle.
  ///
  /// In hu, this message translates to:
  /// **'Add meg a téma nevét'**
  String get s_c_themes_create_subtitle;

  /// No description provided for @s_c_themes_create_placeholder.
  ///
  /// In hu, this message translates to:
  /// **'A téma neve'**
  String get s_c_themes_create_placeholder;

  /// No description provided for @s_c_themes_delete_title.
  ///
  /// In hu, this message translates to:
  /// **'Téma törlése'**
  String get s_c_themes_delete_title;

  /// No description provided for @s_c_themes_delete_subtitle.
  ///
  /// In hu, this message translates to:
  /// **'Biztosan törölni szeretnéd ezt a témát? Ez a művelet visszavonható.'**
  String get s_c_themes_delete_subtitle;

  /// No description provided for @s_c_themes_delete_confirm.
  ///
  /// In hu, this message translates to:
  /// **'Törlés'**
  String get s_c_themes_delete_confirm;

  /// No description provided for @s_ci_child_protection.
  ///
  /// In hu, this message translates to:
  /// **'Gyermekvédelem'**
  String get s_ci_child_protection;

  /// No description provided for @ic_ace.
  ///
  /// In hu, this message translates to:
  /// **'Aszexuális'**
  String get ic_ace;

  /// No description provided for @ic_ace_f.
  ///
  /// In hu, this message translates to:
  /// **'Aszexuális'**
  String get ic_ace_f;

  /// No description provided for @ic_bi.
  ///
  /// In hu, this message translates to:
  /// **'Biszexuális'**
  String get ic_bi;

  /// No description provided for @ic_bi_f.
  ///
  /// In hu, this message translates to:
  /// **'Biszexuális'**
  String get ic_bi_f;

  /// No description provided for @ic_cactus.
  ///
  /// In hu, this message translates to:
  /// **'Kaktuszliget'**
  String get ic_cactus;

  /// No description provided for @ic_cc.
  ///
  /// In hu, this message translates to:
  /// **'Kreatív Felhő'**
  String get ic_cc;

  /// No description provided for @ic_enby.
  ///
  /// In hu, this message translates to:
  /// **'Nembináris'**
  String get ic_enby;

  /// No description provided for @ic_enby_f.
  ///
  /// In hu, this message translates to:
  /// **'Nembináris'**
  String get ic_enby_f;

  /// No description provided for @ic_fidesz.
  ///
  /// In hu, this message translates to:
  /// **'Narancs'**
  String get ic_fidesz;

  /// No description provided for @ic_filc.
  ///
  /// In hu, this message translates to:
  /// **'Filc Napló'**
  String get ic_filc;

  /// No description provided for @ic_filco.
  ///
  /// In hu, this message translates to:
  /// **'Filc . O'**
  String get ic_filco;

  /// No description provided for @ic_galaxy.
  ///
  /// In hu, this message translates to:
  /// **'Galaxis'**
  String get ic_galaxy;

  /// No description provided for @ic_gay.
  ///
  /// In hu, this message translates to:
  /// **'Meleg'**
  String get ic_gay;

  /// No description provided for @ic_gay_f.
  ///
  /// In hu, this message translates to:
  /// **'Meleg'**
  String get ic_gay_f;

  /// No description provided for @ic_half_firka_2.
  ///
  /// In hu, this message translates to:
  /// **'Revolution'**
  String get ic_half_firka_2;

  /// No description provided for @ic_kreta.
  ///
  /// In hu, this message translates to:
  /// **'eFIRKA'**
  String get ic_kreta;

  /// No description provided for @ic_lesb.
  ///
  /// In hu, this message translates to:
  /// **'Leszbikus'**
  String get ic_lesb;

  /// No description provided for @ic_lesb_f.
  ///
  /// In hu, this message translates to:
  /// **'Leszbikus'**
  String get ic_lesb_f;

  /// No description provided for @ic_lgbtq.
  ///
  /// In hu, this message translates to:
  /// **'LMGBTQ+'**
  String get ic_lgbtq;

  /// No description provided for @ic_lgbtq_f.
  ///
  /// In hu, this message translates to:
  /// **'LMGBTQ+'**
  String get ic_lgbtq_f;

  /// No description provided for @ic_lgbtqp.
  ///
  /// In hu, this message translates to:
  /// **'Progresszió'**
  String get ic_lgbtqp;

  /// No description provided for @ic_lgbtqp_f.
  ///
  /// In hu, this message translates to:
  /// **'Progresszió'**
  String get ic_lgbtqp_f;

  /// No description provided for @ic_lidl.
  ///
  /// In hu, this message translates to:
  /// **'Bevásárlás'**
  String get ic_lidl;

  /// No description provided for @ic_mkkp.
  ///
  /// In hu, this message translates to:
  /// **'Ingyen jegyek'**
  String get ic_mkkp;

  /// No description provided for @ic_nuke.
  ///
  /// In hu, this message translates to:
  /// **'Nukleáris'**
  String get ic_nuke;

  /// No description provided for @ic_modern.
  ///
  /// In hu, this message translates to:
  /// **'Modern'**
  String get ic_modern;

  /// No description provided for @ic_o1g.
  ///
  /// In hu, this message translates to:
  /// **'O1G'**
  String get ic_o1g;

  /// No description provided for @ic_old.
  ///
  /// In hu, this message translates to:
  /// **'Domain Dév Dévid'**
  String get ic_old;

  /// No description provided for @ic_original.
  ///
  /// In hu, this message translates to:
  /// **'Az eredeti'**
  String get ic_original;

  /// No description provided for @ic_paper.
  ///
  /// In hu, this message translates to:
  /// **'Papír'**
  String get ic_paper;

  /// No description provided for @ic_pear.
  ///
  /// In hu, this message translates to:
  /// **'Körte'**
  String get ic_pear;

  /// No description provided for @ic_pixel.
  ///
  /// In hu, this message translates to:
  /// **'Pixel'**
  String get ic_pixel;

  /// No description provided for @ic_pixelized.
  ///
  /// In hu, this message translates to:
  /// **'Pixelizált'**
  String get ic_pixelized;

  /// No description provided for @ic_pride.
  ///
  /// In hu, this message translates to:
  /// **'Űrszívárvány'**
  String get ic_pride;

  /// No description provided for @ic_proto.
  ///
  /// In hu, this message translates to:
  /// **'Prototípus'**
  String get ic_proto;

  /// No description provided for @ic_refilc.
  ///
  /// In hu, this message translates to:
  /// **'reFilc'**
  String get ic_refilc;

  /// No description provided for @ic_refulc.
  ///
  /// In hu, this message translates to:
  /// **'firk’a'**
  String get ic_refulc;

  /// No description provided for @ic_repont.
  ///
  /// In hu, this message translates to:
  /// **'Ötven forint'**
  String get ic_repont;

  /// No description provided for @ic_szivacs.
  ///
  /// In hu, this message translates to:
  /// **'Szivacs'**
  String get ic_szivacs;

  /// No description provided for @ic_tisza.
  ///
  /// In hu, this message translates to:
  /// **'Árad a firka'**
  String get ic_tisza;

  /// No description provided for @ic_trans.
  ///
  /// In hu, this message translates to:
  /// **'Transz'**
  String get ic_trans;

  /// No description provided for @ic_trans_f.
  ///
  /// In hu, this message translates to:
  /// **'Transz'**
  String get ic_trans_f;

  /// No description provided for @ic_void_icon.
  ///
  /// In hu, this message translates to:
  /// **'Semmi'**
  String get ic_void_icon;

  /// No description provided for @ic_xmas1.
  ///
  /// In hu, this message translates to:
  /// **'Rosszak listája'**
  String get ic_xmas1;

  /// No description provided for @ic_xmas2.
  ///
  /// In hu, this message translates to:
  /// **'Ajándék'**
  String get ic_xmas2;

  /// No description provided for @ic_xmas3.
  ///
  /// In hu, this message translates to:
  /// **'reKarácsony'**
  String get ic_xmas3;

  /// No description provided for @s_your_account.
  ///
  /// In hu, this message translates to:
  /// **'Fiókod'**
  String get s_your_account;

  /// No description provided for @s_acc_kreta.
  ///
  /// In hu, this message translates to:
  /// **'eKRÉTA Fiókok'**
  String get s_acc_kreta;

  /// No description provided for @s_acc_accounts.
  ///
  /// In hu, this message translates to:
  /// **'Fiókok'**
  String get s_acc_accounts;

  /// No description provided for @s_neptun_title.
  ///
  /// In hu, this message translates to:
  /// **'ELTE Neptun'**
  String get s_neptun_title;

  /// No description provided for @s_neptun_user_hint.
  ///
  /// In hu, this message translates to:
  /// **'Azonosító (pl. abc123)'**
  String get s_neptun_user_hint;

  /// No description provided for @s_neptun_password_hint.
  ///
  /// In hu, this message translates to:
  /// **'Jelszó'**
  String get s_neptun_password_hint;

  /// No description provided for @s_neptun_totp_code_hint.
  ///
  /// In hu, this message translates to:
  /// **'Add meg a 6-jegyős kódot'**
  String get s_neptun_totp_code_hint;

  /// No description provided for @s_neptun_code_by_email.
  ///
  /// In hu, this message translates to:
  /// **'e-mailben elküldve'**
  String get s_neptun_code_by_email;

  /// No description provided for @s_neptun_confirm_code.
  ///
  /// In hu, this message translates to:
  /// **'Kód megerősítése'**
  String get s_neptun_confirm_code;

  /// No description provided for @s_neptun_login_btn.
  ///
  /// In hu, this message translates to:
  /// **'Bejelentkezés'**
  String get s_neptun_login_btn;

  /// No description provided for @s_neptun_seed_hint.
  ///
  /// In hu, this message translates to:
  /// **'Hitelesítő kulcs (opcionális)'**
  String get s_neptun_seed_hint;

  /// No description provided for @s_neptun_seed_help.
  ///
  /// In hu, this message translates to:
  /// **'Add meg a 2FA hitelesítőd titkos kulcsát. NEM a 6 jegyű kódot.'**
  String get s_neptun_seed_help;

  /// No description provided for @s_neptun_login_with_elte.
  ///
  /// In hu, this message translates to:
  /// **'Bejelentkezés ELTE Neptunnal'**
  String get s_neptun_login_with_elte;

  /// No description provided for @s_neptun_seed_failed.
  ///
  /// In hu, this message translates to:
  /// **'A 2FA automatikus kódgenerálás sikertelen — ellenőrizd a hitelesítő kulcsot.'**
  String get s_neptun_seed_failed;

  /// No description provided for @s_neptun_2fa_rejected.
  ///
  /// In hu, this message translates to:
  /// **'A 2FA kódot elutasította a rendszer — ha a kód helyes, indítsd újra a bejelentkezést és adj meg egy friss kódot.'**
  String get s_neptun_2fa_rejected;

  /// No description provided for @s_neptun_login_failed.
  ///
  /// In hu, this message translates to:
  /// **'Bejelentkezés sikertelen'**
  String get s_neptun_login_failed;

  /// No description provided for @s_acc_add.
  ///
  /// In hu, this message translates to:
  /// **'Új diákfiók hozzáadása'**
  String get s_acc_add;

  /// No description provided for @s_acc_add_teacher.
  ///
  /// In hu, this message translates to:
  /// **'Új tanárfiók hozzáadása'**
  String get s_acc_add_teacher;

  /// No description provided for @s_acc_logout.
  ///
  /// In hu, this message translates to:
  /// **'Kijelentkezés'**
  String get s_acc_logout;

  /// No description provided for @close.
  ///
  /// In hu, this message translates to:
  /// **'Bezárás'**
  String get close;

  /// No description provided for @s_about.
  ///
  /// In hu, this message translates to:
  /// **'Névjegy'**
  String get s_about;

  /// No description provided for @licensesLabel.
  ///
  /// In hu, this message translates to:
  /// **'Licencek'**
  String get licensesLabel;

  /// No description provided for @licenseDescription.
  ///
  /// In hu, this message translates to:
  /// **'Az alkalmazás által használt külső könyvtárak licencei'**
  String get licenseDescription;

  /// No description provided for @wear_phone_unpaired.
  ///
  /// In hu, this message translates to:
  /// **'Az órád nincs párosítva a telefonoddal!'**
  String get wear_phone_unpaired;

  /// No description provided for @wear_phone_disconnected.
  ///
  /// In hu, this message translates to:
  /// **'Az órád nincs csatlakoztatva a telefonoddal!'**
  String get wear_phone_disconnected;

  /// No description provided for @wear_pairing_request_sent.
  ///
  /// In hu, this message translates to:
  /// **'Párosítás folyamatban, nyisd meg az appot a telefonodon'**
  String get wear_pairing_request_sent;

  /// No description provided for @wear_pairing_check_phone.
  ///
  /// In hu, this message translates to:
  /// **'Folytasd a párosítást a telefonodon'**
  String get wear_pairing_check_phone;

  /// No description provided for @wear_try_again.
  ///
  /// In hu, this message translates to:
  /// **'Újra'**
  String get wear_try_again;

  /// No description provided for @copied.
  ///
  /// In hu, this message translates to:
  /// **'Másolva'**
  String get copied;

  /// No description provided for @breakTxt.
  ///
  /// In hu, this message translates to:
  /// **'Szünet'**
  String get breakTxt;

  /// No description provided for @empty_class.
  ///
  /// In hu, this message translates to:
  /// **'Lyukasóra'**
  String get empty_class;

  /// No description provided for @timeLeft.
  ///
  /// In hu, this message translates to:
  /// **'Még {mins} perc'**
  String timeLeft(num mins);

  /// No description provided for @noClasses.
  ///
  /// In hu, this message translates to:
  /// **'Nincs ma iskola, pihend ki magad!'**
  String get noClasses;

  /// No description provided for @noMoreClasses.
  ///
  /// In hu, this message translates to:
  /// **'Nincs több órád ma'**
  String get noMoreClasses;

  /// No description provided for @firstIn.
  ///
  /// In hu, this message translates to:
  /// **'Első órád: {t}'**
  String firstIn(String t);

  /// No description provided for @wearTitle.
  ///
  /// In hu, this message translates to:
  /// **'{n}. óra'**
  String wearTitle(num n);

  /// No description provided for @lessons_tomorrow.
  ///
  /// In hu, this message translates to:
  /// **'{lessons} órád lesz'**
  String lessons_tomorrow(String lessons);

  /// No description provided for @subject.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgy'**
  String get subject;

  /// No description provided for @grade_calculator.
  ///
  /// In hu, this message translates to:
  /// **'Jegy kalkulátor'**
  String get grade_calculator;

  /// No description provided for @grade_calculator_add.
  ///
  /// In hu, this message translates to:
  /// **'Hozzáadás'**
  String get grade_calculator_add;

  /// No description provided for @ghost_grade.
  ///
  /// In hu, this message translates to:
  /// **'Szellem jegy'**
  String get ghost_grade;

  /// No description provided for @ghost_grades.
  ///
  /// In hu, this message translates to:
  /// **'Szellem jegyek'**
  String get ghost_grades;

  /// No description provided for @gradesCount.
  ///
  /// In hu, this message translates to:
  /// **'{count} jegy'**
  String gradesCount(int count);

  /// No description provided for @overall_avg.
  ///
  /// In hu, this message translates to:
  /// **'Összesített átlag'**
  String get overall_avg;

  /// No description provided for @now.
  ///
  /// In hu, this message translates to:
  /// **'Most'**
  String get now;

  /// No description provided for @s_n.
  ///
  /// In hu, this message translates to:
  /// **'Értesítések'**
  String get s_n;

  /// No description provided for @s_n_morning.
  ///
  /// In hu, this message translates to:
  /// **'Reggeli értesítés'**
  String get s_n_morning;

  /// No description provided for @s_n_morning_time.
  ///
  /// In hu, this message translates to:
  /// **'Értesítés ideje iskola előtt'**
  String get s_n_morning_time;

  /// No description provided for @s_n_live_activity.
  ///
  /// In hu, this message translates to:
  /// **'Live Activity'**
  String get s_n_live_activity;

  /// No description provided for @s_n_test.
  ///
  /// In hu, this message translates to:
  /// **'Teszt értesítés küldése'**
  String get s_n_test;

  /// No description provided for @s_wear.
  ///
  /// In hu, this message translates to:
  /// **'Wear OS'**
  String get s_wear;

  /// No description provided for @s_wear_os_support.
  ///
  /// In hu, this message translates to:
  /// **'Wear OS támogatás'**
  String get s_wear_os_support;

  /// No description provided for @s_extras.
  ///
  /// In hu, this message translates to:
  /// **'Extrák'**
  String get s_extras;

  /// No description provided for @s_other.
  ///
  /// In hu, this message translates to:
  /// **'Egyéb'**
  String get s_other;

  /// No description provided for @wearSyncNotificationTitle.
  ///
  /// In hu, this message translates to:
  /// **'Szinkronizálás az órával'**
  String get wearSyncNotificationTitle;

  /// No description provided for @wearSyncNotificationText.
  ///
  /// In hu, this message translates to:
  /// **'Óra adatainak szinkronban tartása'**
  String get wearSyncNotificationText;

  /// No description provided for @wear_sync_with_phone.
  ///
  /// In hu, this message translates to:
  /// **'Nyisd meg a telefonos appot a szinkronizáláshoz'**
  String get wear_sync_with_phone;

  /// No description provided for @wear_syncing.
  ///
  /// In hu, this message translates to:
  /// **'Szinkronizálás...'**
  String get wear_syncing;

  /// No description provided for @wear_next_week.
  ///
  /// In hu, this message translates to:
  /// **'Következő heted'**
  String get wear_next_week;

  /// No description provided for @wear_new_grades.
  ///
  /// In hu, this message translates to:
  /// **'Új jegyek'**
  String get wear_new_grades;

  /// No description provided for @la_privacy_header.
  ///
  /// In hu, this message translates to:
  /// **'Live Activity adatvédelmi tájékoztató'**
  String get la_privacy_header;

  /// No description provided for @la_privacy_intro.
  ///
  /// In hu, this message translates to:
  /// **'A Live Activity funkció használatához bizonyos adatokat kell tárolnunk és feldolgoznunk. Kérjük, olvasd el figyelmesen az alábbi tájékoztatót.'**
  String get la_privacy_intro;

  /// No description provided for @la_privacy_section1_title.
  ///
  /// In hu, this message translates to:
  /// **'Milyen adatokat tárolunk?'**
  String get la_privacy_section1_title;

  /// No description provided for @la_privacy_section1_body.
  ///
  /// In hu, this message translates to:
  /// **'A Live Activity működéséhez az alábbi adatokat tároljuk eszközazonosítóddal együtt:\n\n• Eszköz azonosító (UUID)\n• Eszköz token\n• Live Activity push token\n• APNs push token\n• Eszköz hash\n• Nyelvi beállítás\n• Csengő eltolódása\n\nAz órarendi adataid (lessons tábla) a következőket tartalmazzák:\n• Óra tárgya és időpontja\n• Tanár neve\n• Terem neve\n• Óra sorszáma\n• Óra témája\n• Helyettesítés adatai\n• Elmaradt óra jelzése\n\nAz időzített értesítések (scheduled_notifications tábla) a következőket tartalmazzák:\n• Azonosító\n• Eszköz azonosító\n• Időzített időpont\n• Küldés állapota és ideje\n• Létrehozás és frissítés ideje'**
  String get la_privacy_section1_body;

  /// No description provided for @la_privacy_section2_title.
  ///
  /// In hu, this message translates to:
  /// **'Hogyan védjük az adataidat?'**
  String get la_privacy_section2_title;

  /// No description provided for @la_privacy_section2_body.
  ///
  /// In hu, this message translates to:
  /// **'Komolyan vesszük az adataid biztonságát:\n\n• A devices és lessons táblákban lévő összes adat titkosítva van\n• Az adatokat biztonságos szerveren tároljuk\n• Csak a szükséges időtartamig tároljuk az adatokat'**
  String get la_privacy_section2_body;

  /// No description provided for @la_privacy_section3_title.
  ///
  /// In hu, this message translates to:
  /// **'Meddig tároljuk az adatokat?'**
  String get la_privacy_section3_title;

  /// No description provided for @la_privacy_section3_body.
  ///
  /// In hu, this message translates to:
  /// **'Az adatok tárolása minimális időtartamra korlátozódik:\n\n• Live Activity push token: Addig van tárolva, amíg óráid vannak az adott napon (beleértve az első óra előtti 2 órás időszakot is). Ha nincs több órád, az érték null lesz.\n\n• Órarendi adatok: Csak az órák időtartamára tárolódnak, majd automatikusan törlődnek. Pénteken az utolsó óra után az órarendet tartalmazó tábla teljesen üres lesz.\n\n• Eszközadatok (token, azonosítók): Addig van tárolva, amíg a Live Activity funkció engedélyezve van. A funkció kikapcsolásakor ezek az adatok azonnal törlésre kerülnek.'**
  String get la_privacy_section3_body;

  /// No description provided for @la_privacy_section4_title.
  ///
  /// In hu, this message translates to:
  /// **'Mire használjuk az adatokat?'**
  String get la_privacy_section4_title;

  /// No description provided for @la_privacy_section4_body.
  ///
  /// In hu, this message translates to:
  /// **'Az adatokat kizárólag a Live Activity funkció működtetésére használjuk:\n\n• Élő órarend megjelenítése a lezárási képernyőn\n• Push értesítések küldése óraváltásokkor\n• Az órarend szinkronizálása az eszközödön\n• A hétfő reggeli értesítések kézbesítésének biztosítása a heti adatbázis-ürítés után is\n\nAz adataidat nem adjuk át harmadik félnek, és nem használjuk marketing célokra.'**
  String get la_privacy_section4_body;

  /// No description provided for @la_privacy_section5_title.
  ///
  /// In hu, this message translates to:
  /// **'Jogaid'**
  String get la_privacy_section5_title;

  /// No description provided for @la_privacy_section5_body.
  ///
  /// In hu, this message translates to:
  /// **'A GDPR alapján az alábbi jogokkal rendelkezel:\n\n• Hozzáférési jog: A tárolt adatok típusát ebben az adatvédelmi tájékoztatóban tekintheted meg.\n• Törlési jog: A Live Activity funkció kikapcsolásával minden, a funkcióhoz kapcsolódó adat (eszközazonosítók, órarend) azonnal és véglegesen törlődik a szervereinkről.\n• Módosítási jog: Az órarendi adatok módosítása a Kréta rendszerben történik, az arra jogosult személyek (pl. tanárok) által.\n• Tiltakozási jog: Az adatkezelés ellen bármikor tiltakozhatsz a Live Activity funkció kikapcsolásával.'**
  String get la_privacy_section5_body;

  /// No description provided for @la_privacy_footer.
  ///
  /// In hu, this message translates to:
  /// **'Az adatvédelmi tájékoztató utolsó frissítése: 2025. november'**
  String get la_privacy_footer;

  /// No description provided for @la_privacy_contact.
  ///
  /// In hu, this message translates to:
  /// **'Kérdésed van? Keress minket a support @firka.app címen.'**
  String get la_privacy_contact;

  /// No description provided for @la_privacy_summary1.
  ///
  /// In hu, this message translates to:
  /// **'Eszköz tokenek, Live Activity tokenek, órarendi adatok'**
  String get la_privacy_summary1;

  /// No description provided for @la_privacy_summary2.
  ///
  /// In hu, this message translates to:
  /// **'Titkosított tárolás, biztonságos szerverek'**
  String get la_privacy_summary2;

  /// No description provided for @la_privacy_summary3.
  ///
  /// In hu, this message translates to:
  /// **'Az adatok automatikusan törlődnek, ha már nincs rájuk szükség'**
  String get la_privacy_summary3;

  /// No description provided for @la_title.
  ///
  /// In hu, this message translates to:
  /// **'Live Activity'**
  String get la_title;

  /// No description provided for @la_subtitle.
  ///
  /// In hu, this message translates to:
  /// **'Az órarended élő megjelenítése az eszköz lezárási képernyőjén'**
  String get la_subtitle;

  /// No description provided for @la_privacy_title.
  ///
  /// In hu, this message translates to:
  /// **'Adatvédelmi tájékoztató'**
  String get la_privacy_title;

  /// No description provided for @la_privacy_required.
  ///
  /// In hu, this message translates to:
  /// **'A Live Activity használatához el kell fogadnod az adatvédelmi tájékoztatót'**
  String get la_privacy_required;

  /// No description provided for @la_learn_more.
  ///
  /// In hu, this message translates to:
  /// **'Bővebben'**
  String get la_learn_more;

  /// No description provided for @la_accept.
  ///
  /// In hu, this message translates to:
  /// **'Elfogadom'**
  String get la_accept;

  /// No description provided for @la_decline.
  ///
  /// In hu, this message translates to:
  /// **'Elutasítom'**
  String get la_decline;

  /// No description provided for @omission.
  ///
  /// In hu, this message translates to:
  /// **'Hiányzás'**
  String get omission;

  /// No description provided for @omissions.
  ///
  /// In hu, this message translates to:
  /// **'Hiányzások'**
  String get omissions;

  /// No description provided for @omission_state_excused.
  ///
  /// In hu, this message translates to:
  /// **'Igazolt'**
  String get omission_state_excused;

  /// No description provided for @omission_state_unexcused.
  ///
  /// In hu, this message translates to:
  /// **'Igazolatlan'**
  String get omission_state_unexcused;

  /// No description provided for @omission_state_pending.
  ///
  /// In hu, this message translates to:
  /// **'Függőben'**
  String get omission_state_pending;

  /// No description provided for @omissions_count.
  ///
  /// In hu, this message translates to:
  /// **'{state, select, unexcused{{count} igazolatlan} pending{{count} igazolandó} other{{count}}} hiányzás'**
  String omissions_count(String state, int count);

  /// No description provided for @grade_weight_x1.
  ///
  /// In hu, this message translates to:
  /// **'egyszeres súllyal'**
  String get grade_weight_x1;

  /// No description provided for @grade_weight_x2.
  ///
  /// In hu, this message translates to:
  /// **'dupla súllyal'**
  String get grade_weight_x2;

  /// No description provided for @grade_weight_x3.
  ///
  /// In hu, this message translates to:
  /// **'tripla súllyal'**
  String get grade_weight_x3;

  /// No description provided for @grade_weight_x4.
  ///
  /// In hu, this message translates to:
  /// **'négyszeres súllyal'**
  String get grade_weight_x4;

  /// No description provided for @grade_weight_x5.
  ///
  /// In hu, this message translates to:
  /// **'ötszörös súllyal'**
  String get grade_weight_x5;

  /// No description provided for @grade_weight_percent.
  ///
  /// In hu, this message translates to:
  /// **'{percent}%-os súllyal'**
  String grade_weight_percent(int percent);

  /// No description provided for @surprise_grade_rank_5.
  ///
  /// In hu, this message translates to:
  /// **'LEGENDÁS'**
  String get surprise_grade_rank_5;

  /// No description provided for @surprise_grade_rank_4.
  ///
  /// In hu, this message translates to:
  /// **'KIVÁLÓ'**
  String get surprise_grade_rank_4;

  /// No description provided for @surprise_grade_rank_3.
  ///
  /// In hu, this message translates to:
  /// **'RENDBEN'**
  String get surprise_grade_rank_3;

  /// No description provided for @surprise_grade_rank_2.
  ///
  /// In hu, this message translates to:
  /// **'GYENGE'**
  String get surprise_grade_rank_2;

  /// No description provided for @surprise_grade_rank_1.
  ///
  /// In hu, this message translates to:
  /// **'KATASZTRÓFA'**
  String get surprise_grade_rank_1;

  /// No description provided for @new_grades_card.
  ///
  /// In hu, this message translates to:
  /// **'Új jegyeid vannak'**
  String get new_grades_card;

  /// No description provided for @s_notifications.
  ///
  /// In hu, this message translates to:
  /// **'Értesítések'**
  String get s_notifications;

  /// No description provided for @s_seasonal_only.
  ///
  /// In hu, this message translates to:
  /// **'Csak szezonálisan'**
  String get s_seasonal_only;

  /// No description provided for @s_seasonal_only_toast.
  ///
  /// In hu, this message translates to:
  /// **'Ez csak szezonálisan érhető el, figyeld, mikor nyílik meg!'**
  String get s_seasonal_only_toast;

  /// No description provided for @s_sticker_map.
  ///
  /// In hu, this message translates to:
  /// **'Matrica térkép'**
  String get s_sticker_map;

  /// No description provided for @s_qr_reader.
  ///
  /// In hu, this message translates to:
  /// **'QR-kód olvasó'**
  String get s_qr_reader;

  /// No description provided for @s_feedback.
  ///
  /// In hu, this message translates to:
  /// **'Visszajelzés'**
  String get s_feedback;

  /// No description provided for @s_a_desc.
  ///
  /// In hu, this message translates to:
  /// **'Navigáció, nyelv, csengő, kerekítés'**
  String get s_a_desc;

  /// No description provided for @s_c_desc.
  ///
  /// In hu, this message translates to:
  /// **'Jegyek színe, téma, app ikon'**
  String get s_c_desc;

  /// No description provided for @s_todo.
  ///
  /// In hu, this message translates to:
  /// **'túdú: program this'**
  String get s_todo;

  /// No description provided for @s_surprise_grades.
  ///
  /// In hu, this message translates to:
  /// **'Meglepetés jegyek'**
  String get s_surprise_grades;

  /// No description provided for @s_seasonal_icons.
  ///
  /// In hu, this message translates to:
  /// **'Szezonális app ikonok'**
  String get s_seasonal_icons;

  /// No description provided for @s_uwu_mode.
  ///
  /// In hu, this message translates to:
  /// **'UwU mód'**
  String get s_uwu_mode;

  /// No description provided for @s_calendar_sync.
  ///
  /// In hu, this message translates to:
  /// **'Naptár szinkronizálás'**
  String get s_calendar_sync;

  /// No description provided for @s_save_grades.
  ///
  /// In hu, this message translates to:
  /// **'Jegyek mentése'**
  String get s_save_grades;

  /// No description provided for @s_welcome_msg.
  ///
  /// In hu, this message translates to:
  /// **'Üdvözlő üzenet'**
  String get s_welcome_msg;

  /// No description provided for @s_extras_desc.
  ///
  /// In hu, this message translates to:
  /// **'Meglepetés jegyek, naptár szinkronizálás'**
  String get s_extras_desc;

  /// No description provided for @s_notifications_desc.
  ///
  /// In hu, this message translates to:
  /// **'Jegyek, órarend változások, hiányok'**
  String get s_notifications_desc;

  /// No description provided for @s_notif_push_enabled.
  ///
  /// In hu, this message translates to:
  /// **'Push értesítések engedélyezése'**
  String get s_notif_push_enabled;

  /// No description provided for @s_notif_delivery_method_header.
  ///
  /// In hu, this message translates to:
  /// **'Kézbesítési mód'**
  String get s_notif_delivery_method_header;

  /// No description provided for @s_notif_delivery_auto.
  ///
  /// In hu, this message translates to:
  /// **'Automatikus'**
  String get s_notif_delivery_auto;

  /// No description provided for @s_notif_delivery_fcm.
  ///
  /// In hu, this message translates to:
  /// **'Firebase Cloud Messaging (FCM)'**
  String get s_notif_delivery_fcm;

  /// No description provided for @s_notif_delivery_alarm.
  ///
  /// In hu, this message translates to:
  /// **'Ébresztő (háttérellenőrzés)'**
  String get s_notif_delivery_alarm;

  /// No description provided for @s_notif_wakeup_interval_header.
  ///
  /// In hu, this message translates to:
  /// **'Ellenőrzési gyakoriság'**
  String get s_notif_wakeup_interval_header;

  /// No description provided for @s_notif_wakeup_hourly.
  ///
  /// In hu, this message translates to:
  /// **'Óránként'**
  String get s_notif_wakeup_hourly;

  /// No description provided for @s_notif_wakeup_two_hourly.
  ///
  /// In hu, this message translates to:
  /// **'Kétóránként'**
  String get s_notif_wakeup_two_hourly;

  /// No description provided for @s_notif_categories_header.
  ///
  /// In hu, this message translates to:
  /// **'Kategóriák'**
  String get s_notif_categories_header;

  /// No description provided for @s_notif_grades.
  ///
  /// In hu, this message translates to:
  /// **'Jegyek'**
  String get s_notif_grades;

  /// No description provided for @s_notif_homework_tests.
  ///
  /// In hu, this message translates to:
  /// **'Házi feladatok és dolgozatok'**
  String get s_notif_homework_tests;

  /// No description provided for @s_notif_absences.
  ///
  /// In hu, this message translates to:
  /// **'Hiányzások'**
  String get s_notif_absences;

  /// No description provided for @s_notif_lessons.
  ///
  /// In hu, this message translates to:
  /// **'Órarendváltozások'**
  String get s_notif_lessons;

  /// No description provided for @s_notif_lessons_cancelled.
  ///
  /// In hu, this message translates to:
  /// **'Elmaradt órák'**
  String get s_notif_lessons_cancelled;

  /// No description provided for @s_notif_lessons_substituted.
  ///
  /// In hu, this message translates to:
  /// **'Helyettesítések'**
  String get s_notif_lessons_substituted;

  /// No description provided for @s_notif_messages.
  ///
  /// In hu, this message translates to:
  /// **'Üzenetek'**
  String get s_notif_messages;

  /// No description provided for @s_progress_notification.
  ///
  /// In hu, this message translates to:
  /// **'Folyamatjelző értesítés'**
  String get s_progress_notification;

  /// No description provided for @s_progress_notification_desc.
  ///
  /// In hu, this message translates to:
  /// **'Élő folyamatjelző értesítés a tanítási nap óráiról és szüneteiről'**
  String get s_progress_notification_desc;

  /// No description provided for @progress_notif_channel_name.
  ///
  /// In hu, this message translates to:
  /// **'Tanítási nap folyamata'**
  String get progress_notif_channel_name;

  /// No description provided for @progress_notif_channel_desc.
  ///
  /// In hu, this message translates to:
  /// **'Élő értesítés a mai órák és szünetek állapotáról'**
  String get progress_notif_channel_desc;

  /// No description provided for @progress_notif_lesson_title.
  ///
  /// In hu, this message translates to:
  /// **'{number}. óra: {name}'**
  String progress_notif_lesson_title(String number, String name);

  /// No description provided for @progress_notif_substitution.
  ///
  /// In hu, this message translates to:
  /// **' (Helyettesítés)'**
  String get progress_notif_substitution;

  /// No description provided for @progress_notif_case1_text.
  ///
  /// In hu, this message translates to:
  /// **'{minutes} perc múlva ({timeRange}){room}{substitution}{remaining}'**
  String progress_notif_case1_text(String minutes, String timeRange, String room, String substitution, String remaining);

  /// No description provided for @progress_notif_case2_lesson_text.
  ///
  /// In hu, this message translates to:
  /// **'{minutes} perc van hátra ({timeRange}){room}{substitution}{remaining}'**
  String progress_notif_case2_lesson_text(String minutes, String timeRange, String room, String substitution, String remaining);

  /// No description provided for @progress_notif_case2_break_title.
  ///
  /// In hu, this message translates to:
  /// **'Szünet'**
  String get progress_notif_case2_break_title;

  /// No description provided for @progress_notif_case2_break_text.
  ///
  /// In hu, this message translates to:
  /// **'{minutes} perc van hátra{remaining}'**
  String progress_notif_case2_break_text(String minutes, String remaining);

  /// No description provided for @progress_notif_critical_text.
  ///
  /// In hu, this message translates to:
  /// **'{minutes}p'**
  String progress_notif_critical_text(String minutes);

  /// No description provided for @progress_notif_remaining_lessons_one.
  ///
  /// In hu, this message translates to:
  /// **' - Még 1 óra van hátra'**
  String get progress_notif_remaining_lessons_one;

  /// No description provided for @progress_notif_remaining_lessons_other.
  ///
  /// In hu, this message translates to:
  /// **' - Még {count} óra van hátra'**
  String progress_notif_remaining_lessons_other(String count);

  /// No description provided for @s_fcm_status_title.
  ///
  /// In hu, this message translates to:
  /// **'FCM állapot'**
  String get s_fcm_status_title;

  /// No description provided for @s_fcm_status_initialized.
  ///
  /// In hu, this message translates to:
  /// **'Inicializálva'**
  String get s_fcm_status_initialized;

  /// No description provided for @s_fcm_status_not_initialized.
  ///
  /// In hu, this message translates to:
  /// **'Nincs inicializálva'**
  String get s_fcm_status_not_initialized;

  /// No description provided for @s_fcm_status_token_present.
  ///
  /// In hu, this message translates to:
  /// **'Token megvan'**
  String get s_fcm_status_token_present;

  /// No description provided for @s_fcm_status_token_missing.
  ///
  /// In hu, this message translates to:
  /// **'Nincs token'**
  String get s_fcm_status_token_missing;

  /// No description provided for @s_fcm_status_permission_label.
  ///
  /// In hu, this message translates to:
  /// **'Értesítési engedély'**
  String get s_fcm_status_permission_label;

  /// No description provided for @s_fcm_status_permission_granted.
  ///
  /// In hu, this message translates to:
  /// **'Engedélyezve'**
  String get s_fcm_status_permission_granted;

  /// No description provided for @s_fcm_status_permission_denied.
  ///
  /// In hu, this message translates to:
  /// **'Elutasítva'**
  String get s_fcm_status_permission_denied;

  /// No description provided for @s_fcm_status_permission_unknown.
  ///
  /// In hu, this message translates to:
  /// **'Ismeretlen'**
  String get s_fcm_status_permission_unknown;

  /// No description provided for @s_fcm_status_topic_label.
  ///
  /// In hu, this message translates to:
  /// **'Feliratkozott téma'**
  String get s_fcm_status_topic_label;

  /// No description provided for @s_fcm_status_last_refresh_label.
  ///
  /// In hu, this message translates to:
  /// **'Utolsó token frissítés'**
  String get s_fcm_status_last_refresh_label;

  /// No description provided for @s_fcm_status_last_refresh_never.
  ///
  /// In hu, this message translates to:
  /// **'Még nem történt'**
  String get s_fcm_status_last_refresh_never;

  /// No description provided for @s_fcm_status_refresh_button.
  ///
  /// In hu, this message translates to:
  /// **'Frissítés'**
  String get s_fcm_status_refresh_button;

  /// No description provided for @s_fcm_notify_on_message.
  ///
  /// In hu, this message translates to:
  /// **'Értesítés FCM üzenetkor'**
  String get s_fcm_notify_on_message;

  /// No description provided for @s_fcm_test_notifications_title.
  ///
  /// In hu, this message translates to:
  /// **'Teszt értesítések'**
  String get s_fcm_test_notifications_title;

  /// No description provided for @s_fcm_test_notifications_multi_title.
  ///
  /// In hu, this message translates to:
  /// **'Több fiók szimulálása'**
  String get s_fcm_test_notifications_multi_title;

  /// No description provided for @s_n_all.
  ///
  /// In hu, this message translates to:
  /// **'Összes'**
  String get s_n_all;

  /// No description provided for @s_n_grades.
  ///
  /// In hu, this message translates to:
  /// **'Új jegyek'**
  String get s_n_grades;

  /// No description provided for @s_n_homework_tests.
  ///
  /// In hu, this message translates to:
  /// **'Feladatok & Számonkérések'**
  String get s_n_homework_tests;

  /// No description provided for @s_n_absences.
  ///
  /// In hu, this message translates to:
  /// **'Hiányzások'**
  String get s_n_absences;

  /// No description provided for @s_n_lessons.
  ///
  /// In hu, this message translates to:
  /// **'Órák'**
  String get s_n_lessons;

  /// No description provided for @s_n_messages.
  ///
  /// In hu, this message translates to:
  /// **'Üzenetek'**
  String get s_n_messages;

  /// No description provided for @s_n_by_subject.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgyak szerint'**
  String get s_n_by_subject;

  /// No description provided for @fb_intro.
  ///
  /// In hu, this message translates to:
  /// **'Hibát találtál, vagy van egy ötleted? Írd meg nekünk! Ha megadod az e-mail címed, válaszolunk is rá.'**
  String get fb_intro;

  /// No description provided for @fb_email.
  ///
  /// In hu, this message translates to:
  /// **'E-mail cím (nem kötelező)'**
  String get fb_email;

  /// No description provided for @fb_message.
  ///
  /// In hu, this message translates to:
  /// **'Üzenet'**
  String get fb_message;

  /// No description provided for @fb_attach_logs.
  ///
  /// In hu, this message translates to:
  /// **'Naplók és hibakeresési adatok csatolása'**
  String get fb_attach_logs;

  /// No description provided for @fb_attach_logs_desc.
  ///
  /// In hu, this message translates to:
  /// **'Elküldjük az alkalmazás naplóját és az eszközöd adatait (modell, Android és app verzió), így könnyebben megtaláljuk a hibát. A naplóban személyes adatok is lehetnek.'**
  String get fb_attach_logs_desc;

  /// No description provided for @fb_send.
  ///
  /// In hu, this message translates to:
  /// **'Visszajelzés küldése'**
  String get fb_send;

  /// No description provided for @fb_sending.
  ///
  /// In hu, this message translates to:
  /// **'Küldés…'**
  String get fb_sending;

  /// No description provided for @fb_sent.
  ///
  /// In hu, this message translates to:
  /// **'Megkaptuk az üzeneted, hamarosan válaszolunk e-mailben.'**
  String get fb_sent;

  /// No description provided for @fb_err_email_invalid.
  ///
  /// In hu, this message translates to:
  /// **'Sajnos még nem tudunk hibás e-mail címre válaszolni.'**
  String get fb_err_email_invalid;

  /// No description provided for @fb_err_message_empty.
  ///
  /// In hu, this message translates to:
  /// **'Írd le, miben segíthetünk.'**
  String get fb_err_message_empty;

  /// No description provided for @fb_err_send.
  ///
  /// In hu, this message translates to:
  /// **'Nem sikerült elküldeni az üzenetet, próbáld újra később.'**
  String get fb_err_send;

  /// No description provided for @fb_add_images.
  ///
  /// In hu, this message translates to:
  /// **'Képek csatolása'**
  String get fb_add_images;

  /// No description provided for @fb_images_hint.
  ///
  /// In hu, this message translates to:
  /// **'Legfeljebb 5 kép, egyenként 5 MB-ig.'**
  String get fb_images_hint;

  /// No description provided for @fb_remove_image.
  ///
  /// In hu, this message translates to:
  /// **'Kép eltávolítása'**
  String get fb_remove_image;

  /// No description provided for @fb_err_image_big.
  ///
  /// In hu, this message translates to:
  /// **'Egy kép legfeljebb 5 MB lehet.'**
  String get fb_err_image_big;

  /// No description provided for @fb_err_images_total.
  ///
  /// In hu, this message translates to:
  /// **'A képek együtt legfeljebb 8 MB-ot tehetnek ki.'**
  String get fb_err_images_total;

  /// No description provided for @fb_sent_no_reply.
  ///
  /// In hu, this message translates to:
  /// **'Megkaptuk az üzeneted, köszönjük!'**
  String get fb_sent_no_reply;

  /// No description provided for @fb_sent_title.
  ///
  /// In hu, this message translates to:
  /// **'Elküldtük!'**
  String get fb_sent_title;

  /// No description provided for @coming_soon.
  ///
  /// In hu, this message translates to:
  /// **'Hamarosan érkezik!'**
  String get coming_soon;

  /// No description provided for @s_subj_customize.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgy személyre szabása'**
  String get s_subj_customize;

  /// No description provided for @s_subj_rename.
  ///
  /// In hu, this message translates to:
  /// **'Tantárgy átnevezése'**
  String get s_subj_rename;

  /// No description provided for @s_subj_rename_teacher.
  ///
  /// In hu, this message translates to:
  /// **'Tanár átnevezése'**
  String get s_subj_rename_teacher;

  /// No description provided for @s_subj_rounding.
  ///
  /// In hu, this message translates to:
  /// **'Kerekítés'**
  String get s_subj_rounding;

  /// No description provided for @s_subj_icon.
  ///
  /// In hu, this message translates to:
  /// **'Ikon'**
  String get s_subj_icon;

  /// No description provided for @s_subj_notify_all.
  ///
  /// In hu, this message translates to:
  /// **'Összes'**
  String get s_subj_notify_all;

  /// No description provided for @s_subj_reset.
  ///
  /// In hu, this message translates to:
  /// **'Visszaállítás'**
  String get s_subj_reset;

  /// No description provided for @s_acc_personal_info.
  ///
  /// In hu, this message translates to:
  /// **'Személyes információk'**
  String get s_acc_personal_info;

  /// No description provided for @s_profile_crop.
  ///
  /// In hu, this message translates to:
  /// **'Kép igazítása'**
  String get s_profile_crop;

  /// No description provided for @s_profile_edit.
  ///
  /// In hu, this message translates to:
  /// **'Profil személyre szabása'**
  String get s_profile_edit;

  /// No description provided for @s_profile_photo_change.
  ///
  /// In hu, this message translates to:
  /// **'Profilkép cseréje'**
  String get s_profile_photo_change;

  /// No description provided for @s_profile_photo_remove.
  ///
  /// In hu, this message translates to:
  /// **'Profilkép törlése'**
  String get s_profile_photo_remove;

  /// No description provided for @s_profile_name_edit.
  ///
  /// In hu, this message translates to:
  /// **'Név szerkesztése'**
  String get s_profile_name_edit;

  /// No description provided for @s_profile_name_reset.
  ///
  /// In hu, this message translates to:
  /// **'Eredeti név'**
  String get s_profile_name_reset;

  /// No description provided for @s_profile_birthday.
  ///
  /// In hu, this message translates to:
  /// **'Születésnap'**
  String get s_profile_birthday;

  /// No description provided for @om_tab_absences.
  ///
  /// In hu, this message translates to:
  /// **'Hiányzások'**
  String get om_tab_absences;

  /// No description provided for @om_tab_lates.
  ///
  /// In hu, this message translates to:
  /// **'Késések'**
  String get om_tab_lates;

  /// No description provided for @om_no_missing.
  ///
  /// In hu, this message translates to:
  /// **'Nincs hiányod, szép munka!'**
  String get om_no_missing;

  /// No description provided for @om_tab_missing.
  ///
  /// In hu, this message translates to:
  /// **'Hiányok'**
  String get om_tab_missing;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en', 'hu', 'pl'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de': return AppLocalizationsDe();
    case 'en': return AppLocalizationsEn();
    case 'hu': return AppLocalizationsHu();
    case 'pl': return AppLocalizationsPl();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
