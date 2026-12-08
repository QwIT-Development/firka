import 'dart:convert';
import 'dart:math';

import 'package:firka_common/core/debug_helper.dart';
import 'package:firka_common/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

extension IterableExtensionMap on Iterable<MapEntry<String, dynamic>> {
  Map<String, dynamic> toMap() {
    var map = <String, dynamic>{};
    for (var item in this) {
      map[item.key] = item.value;
    }

    return map;
  }
}

extension IterableExtension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (var element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}

extension FirstUpperExtension on String {
  String firstUpper() {
    if (isEmpty) return this;
    if (length == 1) this[0].toUpperCase();
    return this[0].toUpperCase() + substring(1, length);
  }
}

extension MidnightExtension on DateTime {
  DateTime getMidnight() {
    return subtract(
      Duration(
        hours: hour,
        minutes: minute,
        seconds: second,
        milliseconds: millisecond,
        microseconds: microsecond,
      ),
    );
  }
}

extension SchoolWeekExtension on DateTime {
  int weekNumber() {
    int dayOfYear = int.parse(DateFormat("D").format(this));
    return ((dayOfYear - weekday + 10) / 7).floor();
  }

  bool isAWeek() {
    return weekNumber() % 2 == 0;
  }
}

extension DurationExtension on Duration {
  String formatDuration() {
    String hours = inHours.toString().padLeft(2, '0');
    String minutes = inMinutes.remainder(60).toString().padLeft(2, '0');
    String seconds = inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$hours:$minutes:$seconds";
  }

  String? timeLeft(AppLocalizations l10n) {
    return inMinutes > 0
        ? "${inMinutes + 1} ${l10n.starting_min_plural}"
        : inSeconds > 0
        ? "$inSeconds ${inSeconds == 1 ? l10n.starting_sec : l10n.starting_sec_plural}"
        : null;
  }
}

enum FormatMode {
  yearly,
  mmmd,
  main,
  grades,
  welcome,
  hmm,
  d,
  da,
  dd,
  yyyymmddwedd,
  yyyymmmm,
  yyyymmdd,
  yyyymmddhhmmss,
}

enum Cycle { morning, day, afternoon, night }

extension ComparableExtension<T extends Comparable<T>> on Comparable<T> {
  T min(T other) {
    return compareTo(other) < 0 ? this as T : other;
  }

  bool isBetween(T from, T to) {
    return compareTo(from) > 0 && compareTo(to) < 0;
  }

  T max(T other) {
    return compareTo(other) > 0 ? this as T : other;
  }
}

extension DateExtension on DateTime {
  String? translatedDay(AppLocalizations l10n) {
    var today = timeNow().getMidnight();

    var tomorrowLim = today.add(Duration(days: 2));
    var tomorrow = today.add(Duration(days: 1));
    var yesterday = today.subtract(Duration(days: 1));
    var yesterdayLim = today.subtract(Duration(days: 2));

    if (isAfter(yesterdayLim) && isBefore(today)) {
      return l10n.yesterday;
    }
    if (isAfter(yesterday) && isBefore(tomorrow)) {
      return l10n.today;
    }
    if (isAfter(today) && isBefore(tomorrowLim)) {
      return l10n.tomorrow;
    }

    return null;
  }

  String format(AppLocalizations l10n, FormatMode mode) {
    var weekStart = getMonday();
    var weekEnd = weekStart.add(Duration(days: 6));

    switch (mode) {
      case FormatMode.main:
        var lastWeek = timeNow().getMidnight().subtract(Duration(days: 8));
        var isLastWeek =
            lastWeek.millisecondsSinceEpoch <
            getMidnight().millisecondsSinceEpoch;
        final dayName = DateFormat(
          'EEEE',
          l10n.localeName,
        ).format(this).firstUpper();
        return translatedDay(l10n) ??
            (isLastWeek
                ? "$dayName (${format(l10n, FormatMode.mmmd).firstUpper()})"
                : "${format(l10n, FormatMode.yearly).firstUpper()} ($dayName)");
      case FormatMode.grades:
        return translatedDay(l10n) ?? format(l10n, FormatMode.yearly);
      case FormatMode.yearly:
        return DateFormat('MMMM d', l10n.localeName).format(this);
      case FormatMode.mmmd:
        return DateFormat('MMM d', l10n.localeName).format(this);
      case FormatMode.hmm:
        return DateFormat('H:mm', l10n.localeName).format(this);
      case FormatMode.welcome:
        final dayName = DateFormat(
          'EEEE',
          l10n.localeName,
        ).format(this).firstUpper();
        final monthAbbr = DateFormat(
          'MMM',
          l10n.localeName,
        ).format(this).firstUpper();
        final day = DateFormat('d', l10n.localeName).format(this);
        return "$dayName, $monthAbbr $day";
      case FormatMode.d:
        return DateFormat('d', l10n.localeName).format(this);
      case FormatMode.da:
        return DateFormat(
          'EEEE',
          l10n.localeName,
        ).format(this).substring(0, 2).firstUpper();
      case FormatMode.dd:
        return DateFormat('dd', l10n.localeName).format(this);
      case FormatMode.yyyymmddwedd:
        if (l10n.localeName == "en") {
          return "${DateFormat('yyyy MMM. dd', l10n.localeName).format(weekStart).toLowerCase()}-${DateFormat('dd', l10n.localeName).format(weekEnd)}";
        } else {
          return "${DateFormat('yyyy MMM dd', l10n.localeName).format(weekStart).toLowerCase()}-${DateFormat('dd', l10n.localeName).format(weekEnd)}";
        }
      case FormatMode.yyyymmmm:
        return DateFormat('yyyy MMMM', l10n.localeName).format(this);
      case FormatMode.yyyymmdd:
        return DateFormat('yyyy. MM. dd.', l10n.localeName).format(this);
      case FormatMode.yyyymmddhhmmss:
        return DateFormat(
          'yyyy. MM. dd. H:mm:ss',
          l10n.localeName,
        ).format(this);
    }
  }

  DateTime getMonday() {
    return subtract(Duration(days: weekday - 1));
  }

  DateTime getMonthFirstDay() {
    return DateTime(year, month, 1);
  }

  DateTime getMonthLastDay() {
    return DateTime(year, month + 1, 1).subtract(Duration(days: 1));
  }

  Cycle getDayCycle() {
    var midnight = getMidnight();
    if (isAfter(midnight.add(Duration(hours: 5, minutes: 30))) &&
        isBefore(midnight.add(Duration(hours: 9)))) {
      return Cycle.morning;
    }
    if (isAfter(midnight.add(Duration(hours: 5, minutes: 30))) &&
        isBefore(midnight.add(Duration(hours: 14)))) {
      return Cycle.day;
    }
    if (isAfter(midnight.add(Duration(hours: 5, minutes: 30))) &&
        isBefore(midnight.add(Duration(hours: 18)))) {
      return Cycle.afternoon;
    }

    return Cycle.night;
  }

  DateTime getFirstSchoolDay() {
    DateTime start = copyWith(month: 9, day: 1);
    return isBefore(start) ? start.copyWith(year: start.year - 1) : start;
  }
}

extension DateGrouper<T> on Iterable<T> {
  Map<DateTime, List<T>> groupList(DateTime Function(T elem) getDate) {
    Map<DateTime, List<T>> newList = {};

    for (var elem in this) {
      var date = getDate(elem);
      var day = date.getMidnight();

      if (newList[day] == null) {
        newList[day] = List<T>.empty(growable: true);
      }

      newList[day]!.add(elem);
    }

    return newList;
  }
}

extension RandomColorExtension on Random {
  HSVColor nextVividHSVColor() {
    final hue = nextDouble() * 360;
    final saturation = 0.55 + nextDouble() * 0.45;
    final value = 0.7 + nextDouble() * 0.3;
    return HSVColor.fromAHSV(1.0, hue, saturation, value);
  }
}

extension ColorHexExtension on Color {
  String toHexSetting() =>
      "0x${toARGB32().toRadixString(16).toUpperCase().padLeft(8, '0')}";
}

extension HexSettingExtension on String {
  Color toColorFromHexSetting() => Color(int.tryParse(this) ?? 0xFFFFFFFF);

  List<Color> toColorListFromHexSetting() {
    try {
      final decoded = jsonDecode(this);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString().toColorFromHexSetting())
            .toList();
      }
    } catch (_) {}
    return [];
  }
}

extension ColorListHexExtension on List<Color> {
  String toHexSettingJson() {
    return jsonEncode(map((c) => c.toHexSetting()).toList());
  }
}

extension StringExtension on String {
  bool isNumeric() {
    final regex = RegExp(r'^[+-]?(\d+(\.\d*)?|\.\d+)([eE][+-]?\d+)?$');
    return regex.hasMatch(trim());
  }

  String shortenName([int start = 0]) {
    if (length <= 16 || start >= length) {
      return this;
    }

    int index = indexOf(" ", start);
    if (index == -1) {
      return this;
    }

    String string = substring(start, index);
    if (string.endsWith(".")) {
      return this;
    }

    return replaceRange(
      start,
      index,
      "${string[0]}.",
    ).shortenName(index - string.length + 2 + 1);
  }

  /// Removes CSS font-feature-settings. flutter_html passes values like
  /// `normal` into FontFeature, which requires a 4-character OpenType tag.
  String withoutFontFeatureSettings() {
    return replaceAll(
      RegExp(
        r'''font-feature-settings\s*:\s*[^;}"']+;?''',
        caseSensitive: false,
      ),
      "",
    );
  }
}
