// The runtime's own call types (firka_plugin_runtime::runtime and ::host), in the same
// serde JSON shape as the generated WIT types.
import 'package:firka_plugin_core/src/wit/wit.dart';

Object? _range(TimeRange? r) => r?.toJson();

/// Something the app tells every plugin that holds the hook's permission
sealed class HookCall {
  const HookCall();

  Object toJson();
}

final class AppStartHook extends HookCall {
  const AppStartHook();

  @override
  Object toJson() => 'AppStart';
}

final class AppLifecycleHook extends HookCall {
  const AppLifecycleHook(this.state);

  final AppState state;

  @override
  Object toJson() => {'AppLifecycle': state.toJson()};
}

final class NotificationCheckHook extends HookCall {
  const NotificationCheckHook(this.accountKeys);

  final List<int> accountKeys;

  @override
  Object toJson() => {'NotificationCheck': accountKeys};
}

final class DataSyncedHook extends HookCall {
  const DataSyncedHook(this.account, this.kinds);

  final int account;
  final List<RecordKind> kinds;

  @override
  Object toJson() => {
    'DataSynced': {
      'account': account,
      'kinds': [for (final k in kinds) k.toJson()],
    },
  };
}

final class AccountAddedHook extends HookCall {
  const AccountAddedHook(this.account);

  final Account account;

  @override
  Object toJson() => {'AccountAdded': account.toJson()};
}

final class AccountRemovedHook extends HookCall {
  const AccountRemovedHook(this.accountKey);

  final int accountKey;

  @override
  Object toJson() => {'AccountRemoved': accountKey};
}

/// A call into a platform plugin's backend export
sealed class BackendCall {
  const BackendCall();

  Object toJson();
}

/// [platform] is the leaf id the user picked, like `neptun/ELTE`
final class WebLoginStartUrlCall extends BackendCall {
  const WebLoginStartUrlCall(this.platform, {this.username, this.institution});

  final String platform;
  final String? username;
  final String? institution;

  @override
  Object toJson() => {
    'WebLoginStartUrl': {
      'platform': platform,
      'username': username,
      'institution': institution,
    },
  };
}

final class WebLoginIsRedirectCall extends BackendCall {
  const WebLoginIsRedirectCall(this.url);

  final String url;

  @override
  Object toJson() => {'WebLoginIsRedirect': url};
}

final class WebLoginCompleteCall extends BackendCall {
  const WebLoginCompleteCall(this.platform, this.url);

  final String platform;
  final String url;

  @override
  Object toJson() => {
    'WebLoginComplete': {'platform': platform, 'url': url},
  };
}

final class PasswordLoginCall extends BackendCall {
  const PasswordLoginCall(this.platform, this.username, this.password);

  final String platform;
  final String username;
  final String password;

  @override
  Object toJson() => {
    'PasswordLogin': {
      'platform': platform,
      'username': username,
      'password': password,
    },
  };
}

/// Every call that takes only a session, with an optional time range or extra string
final class SessionCall extends BackendCall {
  const SessionCall(this.kind, this.session, {this.range, this.extra});

  final SessionCallKind kind;
  final Session session;
  final TimeRange? range;
  final String? extra;

  @override
  Object toJson() => {
    kind.json: switch (kind) {
      SessionCallKind.fetchLessons ||
      SessionCallKind.fetchHomework ||
      SessionCallKind.fetchTests ||
      SessionCallKind.fetchNoticeBoard ||
      SessionCallKind.fetchNotes => [session.toJson(), _range(range)],
      SessionCallKind.fetchClassAverages => [session.toJson(), extra],
      _ => session.toJson(),
    },
  };
}

enum SessionCallKind {
  refreshSession('RefreshSession'),
  fetchStudent('FetchStudent'),
  fetchClassGroups('FetchClassGroups'),
  fetchGrades('FetchGrades'),
  fetchLessons('FetchLessons'),
  fetchHomework('FetchHomework'),
  fetchTests('FetchTests'),
  fetchOmissions('FetchOmissions'),
  fetchNoticeBoard('FetchNoticeBoard'),
  fetchNotes('FetchNotes'),
  fetchSubjects('FetchSubjects'),
  fetchClassAverages('FetchClassAverages');

  const SessionCallKind(this.json);

  final String json;
}

final class ImportLegacyCall extends BackendCall {
  const ImportLegacyCall(this.kind, this.json);

  final RecordKind kind;
  final String json;

  @override
  Object toJson() => {
    'ImportLegacy': [kind.toJson(), json],
  };
}

/// What a backend call returned; [value] is the decoded WIT value
final class BackendReply {
  const BackendReply(this.kind, this.value);

  /// The serde case name: Url, IsRedirect, Session, Student, Grades, Legacy, ...
  final String kind;
  final Object? value;

  factory BackendReply.fromJson(Object? json) {
    final entry = (json as Map<String, Object?>).entries.single;
    final v = entry.value;
    return BackendReply(entry.key, switch (entry.key) {
      'Url' => v as String,
      'IsRedirect' => v as bool,
      'Session' => Session.fromJson(v),
      'Legacy' => LegacyRecords.fromJson(v),
      _ => Records.fromJson({entry.key: v}).rows,
    });
  }
}

/// Rows of one record kind
final class Records {
  const Records(this.kind, this.rows);

  final RecordKind kind;
  final List<Object> rows;

  static const _names = {
    'Student': RecordKind.student,
    'ClassGroups': RecordKind.classGroups,
    'Grades': RecordKind.grades,
    'Lessons': RecordKind.lessons,
    'Homework': RecordKind.homework,
    'Tests': RecordKind.tests,
    'Omissions': RecordKind.omissions,
    'Messages': RecordKind.messages,
    'Subjects': RecordKind.subjects,
    'ClassAverages': RecordKind.classAverages,
  };

  factory Records.fromJson(Object? json) {
    final entry = (json as Map<String, Object?>).entries.single;
    final kind =
        _names[entry.key] ??
        (throw FormatException('unknown Records: ${entry.key}'));
    final parse = switch (kind) {
      RecordKind.student => StudentRecord.fromJson,
      RecordKind.classGroups => ClassGroupRecord.fromJson,
      RecordKind.grades => GradeRecord.fromJson,
      RecordKind.lessons => LessonRecord.fromJson,
      RecordKind.homework => HomeworkRecord.fromJson,
      RecordKind.tests => TestRecord.fromJson,
      RecordKind.omissions => OmissionRecord.fromJson,
      RecordKind.messages => MessageRecord.fromJson,
      RecordKind.subjects => SubjectRecord.fromJson,
      RecordKind.classAverages => ClassAverageRecord.fromJson,
    };
    return Records(kind, [for (final e in entry.value as List) parse(e)]);
  }

  Object toJson() => {
    kind.json: [for (final r in rows) (r as dynamic).toJson()],
  };
}

/// A plugin's request for the app's cached school data
sealed class SchoolDataCall {
  const SchoolDataCall(this.account);

  /// null means the active account
  final int? account;

  factory SchoolDataCall.fromJson(Object? json) {
    final entry = (json as Map<String, Object?>).entries.single;
    final v = entry.value as Map<String, Object?>;
    final account = v['account'] as int?;
    return switch (entry.key) {
      'Read' => SchoolDataRead(
        account,
        RecordKind.fromJson(v['kind']),
        v['range'] == null ? null : TimeRange.fromJson(v['range']),
      ),
      'Upsert' => SchoolDataUpsert(account, Records.fromJson(v['records'])),
      'Delete' => SchoolDataDelete(account, RecordKind.fromJson(v['kind']), [
        for (final u in v['uids'] as List) u as String,
      ]),
      _ => throw FormatException('unknown SchoolDataCall: ${entry.key}'),
    };
  }
}

final class SchoolDataRead extends SchoolDataCall {
  const SchoolDataRead(super.account, this.kind, this.range);

  final RecordKind kind;
  final TimeRange? range;
}

final class SchoolDataUpsert extends SchoolDataCall {
  const SchoolDataUpsert(super.account, this.records);

  final Records records;
}

final class SchoolDataDelete extends SchoolDataCall {
  const SchoolDataDelete(super.account, this.kind, this.uids);

  final RecordKind kind;
  final List<String> uids;
}

/// A plugin asking the app's UI to do something
sealed class UiCall {
  const UiCall();

  factory UiCall.fromJson(Object? json) {
    final entry = (json as Map<String, Object?>).entries.single;
    final v = entry.value;
    return switch (entry.key) {
      'Invalidate' => UiInvalidate(v as String),
      'ShowSheet' => UiShowSheet(v as String),
      'ShowPopup' => UiShowPopup(
        (v as Map<String, Object?>)['title'] as String,
        v['body'] as String,
        [
          for (final a in v['actions'] as List)
            ((a as List)[0] as String, a[1] as String),
        ],
      ),
      'Toast' => UiToast(v as String),
      'Close' => UiClose(v as String),
      _ => throw FormatException('unknown UiCall: ${entry.key}'),
    };
  }
}

final class UiInvalidate extends UiCall {
  const UiInvalidate(this.surface);

  final String surface;
}

final class UiShowSheet extends UiCall {
  const UiShowSheet(this.id);

  final String id;
}

final class UiShowPopup extends UiCall {
  const UiShowPopup(this.title, this.body, this.actions);

  final String title;
  final String body;

  /// (action id, label)
  final List<(String, String)> actions;
}

final class UiToast extends UiCall {
  const UiToast(this.text);

  final String text;
}

final class UiClose extends UiCall {
  const UiClose(this.surface);

  final String surface;
}
