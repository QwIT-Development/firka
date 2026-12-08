import 'dart:async';
import 'package:firka_student_common/core/lesson_sync.dart';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:firka_calendar/firka_calendar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:isar_community/isar.dart';
import 'package:logging/logging.dart';

import 'package:kreta_student/client/kreta_client.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka_common/core/debug_helper.dart';
import 'package:firka_student_common/core/subject_overrides.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:kreta_student/data/util.dart';

/// One weekly lesson slot and the days it happens on.
class CalendarSlot {
  final String uid;
  final int hour;
  final int minute;
  final Duration duration;
  final String title;
  final String description;
  final String location;
  final Set<DateTime> days = {};

  CalendarSlot({
    required this.uid,
    required this.hour,
    required this.minute,
    required this.duration,
    required this.title,
    required this.description,
    required this.location,
  });
}

class CalendarPlan {
  final inserts = <Map<String, Object?>>[];
  final updates = <Map<String, Object?>>[];
  final deletes = <String>[];

  bool get isEmpty => inserts.isEmpty && updates.isEmpty && deletes.isEmpty;
}

/// Works out the calendar writes that make [existing] match [desired].
///
/// Days before [windowStart] are kept as they are in the calendar.
@visibleForTesting
CalendarPlan planCalendarChanges(
  Map<String, CalendarSlot> desired,
  List<CalendarEventRow> existing,
  DateTime windowStart,
) {
  final plan = CalendarPlan();

  // Two isolates syncing at once can both insert the same event
  final rows = <String, CalendarEventRow>{};
  for (final row in existing) {
    final kept = rows[row.uid];
    if (kept == null) {
      rows[row.uid] = row;
    } else if (int.parse(row.id) < int.parse(kept.id)) {
      plan.deletes.add(kept.id);
      rows[row.uid] = row;
    } else {
      plan.deletes.add(row.id);
    }
  }

  for (final uid in {...rows.keys, ...desired.keys}) {
    final row = rows[uid];
    final slot = desired[uid];
    final parsed = row == null ? null : _parseRow(row);
    // Not in the shape Firka writes, most likely edited by the user
    if (row != null && parsed == null) plan.deletes.add(row.id);

    final days = <DateTime>{
      if (parsed != null) ...parsed.days.where((d) => d.isBefore(windowStart)),
      ...?slot?.days,
    };
    if (days.isEmpty) {
      if (parsed != null) plan.deletes.add(row!.id);
      continue;
    }

    final start = slot != null
        ? (hour: slot.hour, minute: slot.minute)
        : (hour: parsed!.start.hour, minute: parsed.start.minute);
    final duration = slot?.duration ?? parsed!.duration;
    final spec = _eventTimes(days, start.hour, start.minute, duration);

    if (parsed == null) {
      plan.inserts.add({
        'uid': uid,
        'title': slot!.title,
        'description': slot.description,
        'location': slot.location,
        ...spec,
      });
      continue;
    }

    final unchanged =
        parsed.start.millisecondsSinceEpoch == spec['dtstart'] &&
        parsed.duration == duration &&
        setEquals(parsed.days, days);
    if (!unchanged) plan.updates.add({'id': row!.id, ...spec});
  }

  return plan;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

String _two(int n) => n.toString().padLeft(2, '0');

/// The UTC form RRULE UNTIL and EXDATE take, e.g. 20261207T070000Z
String _utc(DateTime d) {
  final u = d.toUtc();
  return '${u.year.toString().padLeft(4, '0')}${_two(u.month)}${_two(u.day)}'
      'T${_two(u.hour)}${_two(u.minute)}${_two(u.second)}Z';
}

DateTime _parseUtc(String s) => DateTime.utc(
  int.parse(s.substring(0, 4)),
  int.parse(s.substring(4, 6)),
  int.parse(s.substring(6, 8)),
  int.parse(s.substring(9, 11)),
  int.parse(s.substring(11, 13)),
  int.parse(s.substring(13, 15)),
);

final _durationPattern = RegExp(
  r'^P(?:(\d+)D)?T?(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$',
);

/// The local day of an RFC 5545 DATE or DATE-TIME, UTC or floating
DateTime _icalDay(String s) => s.endsWith('Z')
    ? _day(_parseUtc(s).toLocal())
    : DateTime(
        int.parse(s.substring(0, 4)),
        int.parse(s.substring(4, 6)),
        int.parse(s.substring(6, 8)),
      );

({DateTime start, Duration duration, Set<DateTime> days})? _parseRow(
  CalendarEventRow row,
) {
  try {
    final start = DateTime.fromMillisecondsSinceEpoch(row.dtstart);
    Duration duration;
    if (row.dtend != null) {
      duration = Duration(milliseconds: row.dtend! - row.dtstart);
    } else {
      final match = _durationPattern.firstMatch(row.duration!)!;
      int part(int i) => int.parse(match.group(i) ?? '0');
      duration = Duration(
        days: part(1),
        hours: part(2),
        minutes: part(3),
        seconds: part(4),
      );
    }

    final first = _day(start);
    if (row.rrule == null) {
      return (start: start, duration: duration, days: {first});
    }

    var interval = 1;
    DateTime? until;
    for (final part in row.rrule!.split(';')) {
      final eq = part.indexOf('=');
      if (eq < 0) continue;
      final value = part.substring(eq + 1);
      switch (part.substring(0, eq)) {
        case 'INTERVAL':
          interval = int.parse(value);
        case 'UNTIL':
          until = _icalDay(value);
      }
    }
    if (until == null) return null;

    // Sync adapters may rewrite EXDATE as "TZID;date,date", one line each
    final excluded = <DateTime>{};
    for (final line in row.exdate?.split('\n') ?? const <String>[]) {
      for (final s in line.substring(line.indexOf(';') + 1).split(',')) {
        if (s.trim().isNotEmpty) excluded.add(_icalDay(s.trim()));
      }
    }
    final days = <DateTime>{};
    for (var k = 0; ; k++) {
      final d = DateTime(first.year, first.month, first.day + 7 * interval * k);
      if (d.isAfter(until)) break;
      if (!excluded.contains(d)) days.add(d);
    }
    return (start: start, duration: duration, days: days);
  } catch (_) {
    return null;
  }
}

/// The widest week interval that fits all [days], the rest as EXDATEs.
Map<String, Object?> _eventTimes(
  Set<DateTime> days,
  int hour,
  int minute,
  Duration duration,
) {
  final sorted = days.toList()..sort();
  final first = sorted.first;
  final last = sorted.last;
  DateTime startOn(DateTime d) =>
      DateTime(d.year, d.month, d.day, hour, minute);
  // Counted on UTC dates so a DST change does not shorten a day
  int weeksFrom(DateTime d) =>
      DateTime.utc(
        d.year,
        d.month,
        d.day,
      ).difference(DateTime.utc(first.year, first.month, first.day)).inDays ~/
      7;

  final dtstart = startOn(first).millisecondsSinceEpoch;
  final dtend = dtstart + duration.inMilliseconds;
  if (sorted.length == 1) {
    return {'dtstart': dtstart, 'dtend': dtend, 'rrule': null, 'exdate': null};
  }

  var interval = 0;
  for (final d in sorted.skip(1)) {
    interval = interval.gcd(weeksFrom(d));
  }
  final excluded = <String>[];
  for (var w = 0; w <= weeksFrom(last); w += interval) {
    final d = DateTime(first.year, first.month, first.day + 7 * w);
    if (!days.contains(d)) excluded.add(_utc(startOn(d)));
  }

  return {
    'dtstart': dtstart,
    'dtend': dtend,
    'rrule': 'FREQ=WEEKLY;INTERVAL=$interval;UNTIL=${_utc(startOn(last))}',
    'exdate': excluded.isEmpty ? null : excluded.join(','),
  };
}

/// Mirrors the active account's cached timetable into the calendar the user
/// picked.
class CalendarSyncService {
  static final Logger _logger = Logger('CalendarSyncService');

  static Future<void> _queue = Future.value();

  static Future<void> sync(KretaClient client) => _enqueue(() => _sync(client));

  /// Moves the sync to [calendarId], or turns it off when it is empty. The
  /// calendar left behind loses every event Firka wrote into it.
  static Future<void> selectCalendar(KretaClient client, String calendarId) =>
      _enqueue(() async {
        final old = Settings.calendarSyncCalendarId.value;
        if (old == calendarId) return;
        if (old.isNotEmpty) await FirkaCalendar.deleteEvents(old);
        await Settings.calendarSyncCalendarId.set(calendarId);
        await _sync(client);
      });

  static Future<void> _enqueue(Future<void> Function() work) {
    final next = _queue.then((_) => work()).catchError((
      Object e,
      StackTrace st,
    ) {
      _logger.warning('Calendar sync failed: $e', e, st);
    });
    _queue = next;
    return next;
  }

  static Future<void> _sync(KretaClient client) async {
    final calendarId = Settings.calendarSyncCalendarId.value;
    if (!Platform.isAndroid || calendarId.isEmpty) return;
    try {
      final calendars = await FirkaCalendar.listCalendars();
      if (!calendars.any((c) => c.id == calendarId)) {
        _logger.info('Calendar $calendarId is gone, turning sync off');
        await Settings.calendarSyncCalendarId.set('');
        return;
      }

      final monday = timeNow().getMonday();
      final windowStart = DateTime(monday.year, monday.month, monday.day);
      // Without notification wakeups nothing keeps the calendar current, so
      // only the past lessons stay
      final desired = Settings.notifyAll.value
          ? await _desiredSlots(client, windowStart)
          : <String, CalendarSlot>{};
      final existing = await FirkaCalendar.queryEvents(calendarId);
      final plan = planCalendarChanges(desired, existing, windowStart);

      _logger.fine(
        'Calendar sync: ${desired.length} slots, ${existing.length} events, '
        '${plan.inserts.length} inserts, ${plan.updates.length} updates, '
        '${plan.deletes.length} deletes',
      );
      if (plan.isEmpty) return;

      await FirkaCalendar.applyChanges(
        calendarId,
        inserts: plan.inserts,
        updates: plan.updates,
        deletes: plan.deletes,
      );
    } on PlatformException catch (e, st) {
      _logger.warning('Calendar sync failed: ${e.code} ${e.message}', e, st);
    }
  }

  static Future<Map<String, CalendarSlot>> _desiredSlots(
    KretaClient client,
    DateTime windowStart,
  ) async {
    final lessons = await client.cache
        .getClassLessons()
        .and()
        .startGreaterThan(windowStart, include: true)
        .sortByStart()
        .findAll();

    final slots = <String, CalendarSlot>{};
    for (final lesson in lessons) {
      final slot = _slotFor(lesson);
      if (slot == null) continue;
      slots
          .putIfAbsent(slot.uid, () => slot)
          .days
          .add(
            DateTime(lesson.start.year, lesson.start.month, lesson.start.day),
          );
    }
    return slots;
  }

  static CalendarSlot? _slotFor(LessonCacheModel lesson) {
    final cancelled = lesson.isCancelled || lesson.isExcused;
    if (cancelled &&
        Settings.calendarSyncCancelled.value == CalendarSyncCancelled.delete) {
      return null;
    }

    final renames = Settings.calendarSyncRenames.value;
    final subject = lesson.subject.loadAndGet();
    final subjectName =
        ((renames ? subject?.displayName : subject?.name) ?? lesson.name)
            .firstUpper();

    String title;
    var description = '';
    var location = '';
    if (cancelled) {
      title = initData.l10n.empty_class;
      description = subjectName;
    } else {
      title = subjectName;
      if (Settings.calendarSyncMarkTests.value &&
          lesson.test.loadAndGet() != null) {
        title = '📝 $title';
      }

      final teacher =
          lesson.substituteTeacher ??
          (renames && subject != null
              ? subject.displayTeacher(lesson.teacher ?? '')
              : lesson.teacher);
      final room = lesson.roomName ?? '';
      final inDescription =
          Settings.calendarSyncLocation.value ==
          CalendarSyncLocation.description;
      if (!inDescription) location = room;
      description = [
        if (Settings.calendarSyncTeacher.value) teacher ?? '',
        if (inDescription) room,
        if (Settings.calendarSyncTopic.value) lesson.topic ?? '',
      ].where((line) => line.isNotEmpty).join('\n');
    }

    String hm(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';
    final key = sha1
        .convert(
          utf8.encode(
            '${lesson.start.weekday}|${hm(lesson.start)}|${hm(lesson.end)}'
            '|$title|$location|$description',
          ),
        )
        .toString()
        .substring(0, 20);

    return CalendarSlot(
      uid: '$calendarUidPrefix$key',
      hour: lesson.start.hour,
      minute: lesson.start.minute,
      duration: lesson.end.difference(lesson.start),
      title: title,
      description: description,
      location: location,
    );
  }
}
