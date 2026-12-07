import 'package:flutter/services.dart';

/// Every event Firka writes has a UID starting with this, that is how its
/// own events are told apart from the user's in a shared calendar.
const calendarUidPrefix = 'firka-';

class DeviceCalendar {
  final String id;
  final String name;
  final int color;
  final String account;

  const DeviceCalendar({
    required this.id,
    required this.name,
    required this.color,
    required this.account,
  });

  factory DeviceCalendar.fromMap(Map<Object?, Object?> map) => DeviceCalendar(
    id: map['id'] as String,
    name: map['name'] as String,
    color: map['color'] as int,
    account: map['account'] as String,
  );
}

/// The time columns of one of Firka's events, as the provider stores them.
class CalendarEventRow {
  final String id;
  final String uid;
  final int dtstart;
  final int? dtend;
  final String? duration;
  final String? rrule;
  final String? exdate;

  const CalendarEventRow({
    required this.id,
    required this.uid,
    required this.dtstart,
    this.dtend,
    this.duration,
    this.rrule,
    this.exdate,
  });

  factory CalendarEventRow.fromMap(Map<Object?, Object?> map) =>
      CalendarEventRow(
        id: map['id'] as String,
        uid: map['uid'] as String,
        dtstart: map['dtstart'] as int,
        dtend: map['dtend'] as int?,
        duration: map['duration'] as String?,
        rrule: map['rrule'] as String?,
        exdate: map['exdate'] as String?,
      );
}

class FirkaCalendar {
  static const _channel = MethodChannel('app.firka/calendar');

  static Future<List<DeviceCalendar>> listCalendars() async {
    final list = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'listCalendars',
    );
    return (list ?? []).map(DeviceCalendar.fromMap).toList();
  }

  static Future<String> createCalendar(String name, int color) async {
    final id = await _channel.invokeMethod<String>('createCalendar', {
      'name': name,
      'color': color,
    });
    return id!;
  }

  static Future<List<CalendarEventRow>> queryEvents(String calendarId) async {
    final list = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'queryEvents',
      {'calendarId': calendarId, 'uidPrefix': calendarUidPrefix},
    );
    return (list ?? []).map(CalendarEventRow.fromMap).toList();
  }

  static Future<void> applyChanges(
    String calendarId, {
    required List<Map<String, Object?>> inserts,
    required List<Map<String, Object?>> updates,
    required List<String> deletes,
  }) {
    return _channel.invokeMethod('applyChanges', {
      'calendarId': calendarId,
      'inserts': inserts,
      'updates': updates,
      'deletes': deletes,
    });
  }

  /// Removes every event Firka wrote into the calendar, past ones too.
  static Future<void> deleteEvents(String calendarId) {
    return _channel.invokeMethod('deleteEvents', {
      'calendarId': calendarId,
      'uidPrefix': calendarUidPrefix,
    });
  }
}
