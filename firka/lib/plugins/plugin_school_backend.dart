import 'package:firka/plugins/record_mapping.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:firka/core/dev/mock_backend.dart';
import 'package:firka_api/firka_api.dart';
import 'package:path/path.dart' as p;

/// A school backend a plugin provides: every call goes to the plugin's
/// `backend` export.
class PluginSchoolBackend implements SchoolBackend {
  PluginSchoolBackend(this._runtime, this.info, this._backend)
    : platforms = [
        for (final pl in info.platforms)
          LoginPlatform(
            id: pl.id,
            name: pl.name ?? pl.id,
            icon: pl.icon == null
                ? null
                : p.isAbsolute(pl.icon!)
                ? pl.icon!
                : p.join(info.dir, pl.icon!),
            subs: [
              for (final sub in pl.subs)
                LoginPlatform(id: sub.id, name: sub.name),
            ],
          ),
      ];

  final Plugins _runtime;
  final PluginInfo info;
  final BackendInfo _backend;

  @override
  String get id => _backend.id;

  @override
  String get displayName => _backend.displayName;

  @override
  List<LoginPlatform> platforms;

  @override
  Duration get lessonChunk => Duration(days: _backend.lessonChunkDays);

  @override
  WebLogin? get webLogin => _backend.webLogin ? _WebLogin(this) : null;

  @override
  PasswordLogin? get passwordLogin =>
      _backend.passwordLogin ? _PasswordLogin(this) : null;

  /// Maps what the plugin returned to what the app's cache code expects
  Future<T> _call<T>(BackendCall call, T Function(BackendReply) unwrap) async {
    try {
      return unwrap(await _runtime.backend(info.id, call));
    } on BackendException catch (e) {
      throw switch (e.error) {
        wit.BackendErrorSessionExpired() => SessionExpiredException(),
        wit.BackendErrorUnauthorized() => UnauthorizedException(),
        wit.BackendErrorOther(:final value) ||
        wit.BackendErrorNetwork(:final value) ||
        wit.BackendErrorInvalidResponse(:final value) => Exception(value),
        wit.BackendErrorUnsupported() => Exception(
          '${info.id} does not support ${call.runtimeType}',
        ),
      };
    } on PluginCallError catch (e) {
      throw Exception('${info.id} ${call.runtimeType}: ${e.message}');
    }
  }

  Future<List<T>> _records<T extends Identifiable>(
    SessionCallKind kind,
    BackendSession s, {
    wit.TimeRange? range,
    String? extra,
  }) => _call(
    SessionCall(kind, sessionToWit(s), range: range, extra: extra),
    (reply) => recordsFromWit<T>(reply.value as Records),
  );

  @override
  Future<BackendSession> refreshSession(BackendSession s) => _call(
    SessionCall(SessionCallKind.refreshSession, sessionToWit(s)),
    _session,
  );

  BackendSession _session(BackendReply reply) => sessionFromWit(
    reply.value as wit.Session,
    legacyCacheSalt: _backend.legacyCacheSalt,
  );

  @override
  Future<List<GradeRecord>> legacyGrades(String json) => _call(
    ImportLegacyCall(wit.RecordKind.grades, json),
    (reply) => switch (reply.value) {
      wit.LegacyRecordsGrades(:final value) => [for (final g in value) g.toApi],
      _ => throw Exception('${info.id} answered grades with ${reply.value}'),
    },
  );

  @override
  Future<List<StudentRecord>> fetchStudent(BackendSession s) =>
      _records(SessionCallKind.fetchStudent, s);

  @override
  Future<List<ClassGroupRecord>> fetchClassGroups(BackendSession s) =>
      _records(SessionCallKind.fetchClassGroups, s);

  @override
  Future<List<GradeRecord>> fetchGrades(BackendSession s) =>
      _records(SessionCallKind.fetchGrades, s);

  @override
  Future<List<LessonRecord>> fetchLessons(
    BackendSession s,
    DateTime from,
    DateTime to,
  ) => _records(SessionCallKind.fetchLessons, s, range: rangeToWit(from, to));

  @override
  Future<List<HomeworkRecord>> fetchHomework(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  }) => _records(SessionCallKind.fetchHomework, s, range: rangeToWit(from, to));

  @override
  Future<List<TestRecord>> fetchTests(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  }) => _records(SessionCallKind.fetchTests, s, range: rangeToWit(from, to));

  @override
  Future<List<OmissionRecord>> fetchOmissions(BackendSession s) =>
      _records(SessionCallKind.fetchOmissions, s);

  @override
  Future<List<MessageRecord>> fetchNoticeBoard(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  }) => _records(
    SessionCallKind.fetchNoticeBoard,
    s,
    range: rangeToWit(from, to),
  );

  @override
  Future<List<MessageRecord>> fetchNotes(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  }) => _records(SessionCallKind.fetchNotes, s, range: rangeToWit(from, to));

  @override
  Future<List<SubjectRecord>> fetchSubjects(BackendSession s) =>
      _records(SessionCallKind.fetchSubjects, s);

  @override
  Future<List<ClassAverageRecord>> fetchClassAverages(
    BackendSession s,
    String educationalOrderUid,
  ) => _records(
    SessionCallKind.fetchClassAverages,
    s,
    extra: educationalOrderUid,
  );
}

class _WebLogin implements WebLogin {
  const _WebLogin(this._backend);

  final PluginSchoolBackend _backend;

  @override
  Future<Uri> startUrl(
    String platform, {
    String? username,
    String? institution,
  }) => _backend._call(
    WebLoginStartUrlCall(
      platform,
      username: username,
      institution: institution,
    ),
    // the plugin's own requests are rewritten by the runtime, the webview's
    // are not
    (reply) => Uri.parse(MockBackend.rewrite(reply.value as String)),
  );

  @override
  Future<bool> isRedirect(Uri uri) => _backend._call(
    WebLoginIsRedirectCall(uri.toString()),
    (reply) => reply.value as bool,
  );

  @override
  Future<BackendSession> complete(String platform, Uri redirect) =>
      _backend._call(
        WebLoginCompleteCall(platform, redirect.toString()),
        (reply) => _backend._session(reply),
      );
}

class _PasswordLogin implements PasswordLogin {
  const _PasswordLogin(this._backend);

  final PluginSchoolBackend _backend;

  @override
  Future<BackendSession> login(
    String platform,
    String username,
    String password,
  ) => _backend._call(
    PasswordLoginCall(platform, username, password),
    (reply) => _backend._session(reply),
  );
}
