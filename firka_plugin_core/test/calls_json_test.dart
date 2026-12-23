// The hand-written call types must read and write exactly what serde does in Rust
import 'dart:convert';
import 'dart:io';

import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fixture = jsonDecode(
    File('test/fixtures/wit.json').readAsStringSync(),
  ) as Map<String, Object?>;
  Object? at(String key) => fixture[key];

  test('calls Dart sends match the Rust encoding', () {
    final lessons = at('BackendCall#fetch-lessons')! as Map<String, Object?>;
    final args = lessons['FetchLessons']! as List;
    final session = Session.fromJson(args[0]);
    final range = TimeRange.fromJson(args[1]);

    expect(
      SessionCall(SessionCallKind.fetchLessons, session, range: range).toJson(),
      at('BackendCall#fetch-lessons'),
    );
    expect(
      const ImportLegacyCall(RecordKind.grades, '{}').toJson(),
      at('BackendCall#import-legacy'),
    );
    expect(
      const WebLoginStartUrlCall('kreta_student', username: 'student').toJson(),
      at('BackendCall#web-login-start-url'),
    );
    expect(const AppStartHook().toJson(), at('HookCall#app-start'));
    expect(
      const NotificationCheckHook([1, 2]).toJson(),
      at('HookCall#notification-check'),
    );
    expect(
      const DataSyncedHook(987654321, [
        RecordKind.grades,
        RecordKind.lessons,
      ]).toJson(),
      at('HookCall#data-synced'),
    );
    final account = (at('HookCall#account-added')! as Map)['AccountAdded'];
    expect(
      AccountAddedHook(Account.fromJson(account)).toJson(),
      at('HookCall#account-added'),
    );
  });

  test('calls Dart receives decode from the Rust encoding', () {
    expect(BackendReply.fromJson(at('BackendReply#is-redirect')).value, true);
    expect(
      BackendReply.fromJson(at('BackendReply#session')).value,
      isA<Session>(),
    );
    expect(
      BackendReply.fromJson(at('BackendReply#legacy')).value,
      isA<LegacyRecordsGrades>(),
    );

    final upsert = SchoolDataCall.fromJson(
      at('SchoolDataCall#upsert'),
    ) as SchoolDataUpsert;
    expect(upsert.account, 5);
    expect(upsert.records.kind, RecordKind.lessons);
    expect(
      upsert.records.toJson(),
      (at('SchoolDataCall#upsert')! as Map)['Upsert']['records'],
    );
    final read =
        SchoolDataCall.fromJson(at('SchoolDataCall#read')) as SchoolDataRead;
    expect(
      (read.account, read.kind, read.range),
      (null, RecordKind.homework, null),
    );
    final delete = SchoolDataCall.fromJson(
      at('SchoolDataCall#delete'),
    ) as SchoolDataDelete;
    expect(delete.uids, ['a']);
    expect(
      Records.fromJson(at('Records#messages')).toJson(),
      at('Records#messages'),
    );

    final popup = UiCall.fromJson(at('UiCall#show-popup')) as UiShowPopup;
    expect(popup.actions, [('cancel', 'Mégse'), ('ok', 'OK')]);
    expect((UiCall.fromJson(at('UiCall#toast')) as UiToast).text, 'Kész');
  });
}
