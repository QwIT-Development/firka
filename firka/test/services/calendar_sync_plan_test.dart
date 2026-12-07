import 'package:firka/services/calendar_sync_service.dart';
import 'package:firka_calendar/firka_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

// Run with TZ=Europe/Budapest, the expected UTC strings assume it.
void main() {
  final windowStart = DateTime(2026, 12, 7);
  const uid = 'firka-matek';

  CalendarSlot slot(List<DateTime> days, {String title = 'Matek'}) =>
      CalendarSlot(
        uid: uid,
        hour: 8,
        minute: 0,
        duration: const Duration(minutes: 45),
        title: title,
        description: '',
        location: '',
      )..days.addAll(days);

  CalendarEventRow rowFrom(
    Map<String, Object?> spec, {
    String id = '1',
  }) => CalendarEventRow(
    id: id,
    uid: spec['uid'] as String? ?? uid,
    dtstart: spec['dtstart'] as int,
    dtend: spec['rrule'] == null ? spec['dtend'] as int : null,
    duration: spec['rrule'] == null
        ? null
        : 'P${((spec['dtend'] as int) - (spec['dtstart'] as int)) ~/ 1000}S',
    rrule: spec['rrule'] as String?,
    exdate: spec['exdate'] as String?,
  );

  test('weekly lessons become one event, the missing week an EXDATE', () {
    final plan = planCalendarChanges(
      {
        uid: slot([
          DateTime(2026, 12, 7),
          DateTime(2026, 12, 14),
          DateTime(2026, 12, 28),
        ]),
      },
      [],
      windowStart,
    );

    expect(plan.updates, isEmpty);
    expect(plan.deletes, isEmpty);
    expect(plan.inserts, hasLength(1));
    final insert = plan.inserts.single;
    expect(insert['dtstart'], DateTime(2026, 12, 7, 8).millisecondsSinceEpoch);
    expect(insert['rrule'], 'FREQ=WEEKLY;INTERVAL=1;UNTIL=20261228T070000Z');
    expect(insert['exdate'], '20261221T070000Z');
  });

  test('every other week uses an interval of two', () {
    final plan = planCalendarChanges(
      {
        uid: slot([DateTime(2026, 12, 7), DateTime(2026, 12, 21)]),
      },
      [],
      windowStart,
    );

    expect(
      plan.inserts.single['rrule'],
      'FREQ=WEEKLY;INTERVAL=2;UNTIL=20261221T070000Z',
    );
    expect(plan.inserts.single['exdate'], isNull);
  });

  test('nothing is written when the calendar already matches', () {
    final desired = {
      uid: slot([
        DateTime(2026, 12, 7),
        DateTime(2026, 12, 14),
        DateTime(2026, 12, 28),
      ]),
    };
    final inserted = planCalendarChanges(desired, [], windowStart).inserts;

    final plan = planCalendarChanges(desired, [
      rowFrom(inserted.single),
    ], windowStart);

    expect(plan.isEmpty, isTrue);
  });

  test('a one-off change is an EXDATE and a single event', () {
    final regular = slot([
      DateTime(2026, 12, 7),
      DateTime(2026, 12, 14),
      DateTime(2026, 12, 28),
    ]);
    final existing = rowFrom(
      planCalendarChanges({uid: regular}, [], windowStart).inserts.single,
    );

    final substituted = CalendarSlot(
      uid: 'firka-helyettes',
      hour: 8,
      minute: 0,
      duration: const Duration(minutes: 45),
      title: 'Matek',
      description: 'Helyettes Tanár',
      location: '',
    )..days.add(DateTime(2026, 12, 14));
    final plan = planCalendarChanges(
      {
        uid: slot([DateTime(2026, 12, 7), DateTime(2026, 12, 28)]),
        substituted.uid: substituted,
      },
      [existing],
      windowStart,
    );

    expect(plan.deletes, isEmpty);
    expect(plan.updates.single['id'], '1');
    expect(plan.updates.single['rrule'], contains('INTERVAL=3'));
    expect(plan.updates.single['exdate'], isNull);
    expect(plan.inserts.single['uid'], 'firka-helyettes');
    expect(plan.inserts.single['rrule'], isNull);
  });

  test('past weeks are kept, the rest is cut when a lesson stops', () {
    final existing = rowFrom(
      planCalendarChanges(
        {
          uid: slot([DateTime(2026, 11, 30), DateTime(2026, 12, 7)]),
        },
        [],
        DateTime(2026, 11, 30),
      ).inserts.single,
    );

    final plan = planCalendarChanges({}, [existing], windowStart);

    expect(plan.inserts, isEmpty);
    expect(plan.deletes, isEmpty);
    expect(
      plan.updates.single['dtstart'],
      DateTime(2026, 11, 30, 8).millisecondsSinceEpoch,
    );
    expect(plan.updates.single['rrule'], isNull);
  });

  test('an event only in the current week is deleted when it stops', () {
    final existing = rowFrom(
      planCalendarChanges(
        {
          uid: slot([DateTime(2026, 12, 7)]),
        },
        [],
        windowStart,
      ).inserts.single,
    );

    final plan = planCalendarChanges({}, [existing], windowStart);

    expect(plan.deletes, ['1']);
    expect(plan.updates, isEmpty);
  });

  test('a duplicate event keeps the oldest row', () {
    final desired = {
      uid: slot([DateTime(2026, 12, 7)]),
    };
    final spec = planCalendarChanges(desired, [], windowStart).inserts.single;

    final plan = planCalendarChanges(desired, [
      rowFrom(spec, id: '9'),
      rowFrom(spec, id: '4'),
    ], windowStart);

    expect(plan.deletes, ['9']);
    expect(plan.inserts, isEmpty);
    expect(plan.updates, isEmpty);
  });

  test('the lesson keeps its local time across a DST change', () {
    final plan = planCalendarChanges(
      {
        uid: slot([DateTime(2027, 3, 22), DateTime(2027, 3, 29)]),
      },
      [],
      windowStart,
    );

    // 08:00 is 07:00Z in winter and 06:00Z in summer
    expect(
      plan.inserts.single['dtstart'],
      DateTime.utc(2027, 3, 22, 7).millisecondsSinceEpoch,
    );
    expect(
      plan.inserts.single['rrule'],
      'FREQ=WEEKLY;INTERVAL=1;UNTIL=20270329T060000Z',
    );

    final again = planCalendarChanges(
      {
        uid: slot([DateTime(2027, 3, 22), DateTime(2027, 3, 29)]),
      },
      [rowFrom(plan.inserts.single)],
      windowStart,
    );
    expect(again.isEmpty, isTrue);
  });

  test('an event rewritten by a sync adapter still matches', () {
    final plan = planCalendarChanges(
      {
        uid: slot([
          DateTime(2026, 12, 7),
          DateTime(2026, 12, 14),
          DateTime(2026, 12, 28),
        ]),
      },
      [
        CalendarEventRow(
          id: '1',
          uid: uid,
          dtstart: DateTime(2026, 12, 7, 8).millisecondsSinceEpoch,
          duration: 'PT45M',
          rrule: 'FREQ=WEEKLY;WKST=MO;UNTIL=20261228;',
          exdate: 'Europe/Budapest;20261221T080000',
        ),
      ],
      windowStart,
    );

    expect(plan.isEmpty, isTrue);
  });

  test('an event Firka cannot read is replaced', () {
    final plan = planCalendarChanges(
      {
        uid: slot([DateTime(2026, 12, 7), DateTime(2026, 12, 14)]),
      },
      [
        CalendarEventRow(
          id: '1',
          uid: uid,
          dtstart: DateTime(2026, 12, 7, 8).millisecondsSinceEpoch,
          duration: 'P2700S',
          rrule: 'FREQ=WEEKLY;COUNT=2',
        ),
      ],
      windowStart,
    );

    expect(plan.deletes, ['1']);
    expect(plan.updates, isEmpty);
    expect(plan.inserts.single['uid'], uid);
  });
}
