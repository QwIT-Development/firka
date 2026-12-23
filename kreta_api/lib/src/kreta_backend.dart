import 'dart:io';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:dio/dio.dart';
import 'package:firka_api/firka_api.dart';
import 'package:logging/logging.dart';

import 'endpoints.dart';
import 'kreta_constants.dart';
import 'kreta_mapper.dart';
import 'model/class_group.dart';
import 'model/dkt_subject.dart';
import 'model/grade.dart';
import 'model/homework.dart';
import 'model/notice_board.dart';
import 'model/omission.dart';
import 'model/student.dart';
import 'model/test.dart';
import 'model/timetable.dart';
import 'resp/token_grant.dart';

const _tokenRefreshRetryDelays = [1000, 3000, 5000];

/// The one [LoginPlatform] leaf KRÉTA accounts are on
const kretaPlatform = 'kreta_student';

class KretaBackend implements SchoolBackend {
  final BackendHost host;
  final _log = Logger('KretaBackend');

  KretaBackend(this.host);

  @override
  String get id => 'kreta';

  @override
  String get displayName => 'e-Kréta';

  @override
  Duration get lessonChunk => const Duration(days: 14);

  @override
  List<LoginPlatform> get platforms => const [
    LoginPlatform(id: 'kreta_student', name: 'KRÉTA Diákoknak'),
  ];

  @override
  late final WebLogin webLogin = _KretaWebLogin(this);

  @override
  late final PasswordLogin passwordLogin = _KretaPasswordLogin(this);

  String get _userAgent => Platform.isAndroid
      ? '${KretaConstants.applicationId}/${KretaConstants.applicationVersion}'
            '/${host.deviceModel}'
            '/${host.osVersion}'
            '/${host.sdkVersion}'
      : 'eKretaStudent/264745 CFNetwork/1494.0.7 Darwin/23.4.0';

  Map<String, String> get _formHeaders => {
    'content-type': 'application/x-www-form-urlencoded; charset=UTF-8',
    'accept': '*/*',
    'user-agent': _userAgent,
  };

  static BackendSession sessionFromTokenGrant(TokenGrantResponse resp) {
    final payload = JWT.decode(resp.idToken).payload as Map<String, dynamic>;
    int? tokenVersion;
    final iat = payload['iat'];
    if (iat is int) {
      tokenVersion = iat * 1000;
    } else if (iat is String) {
      final parsed = int.tryParse(iat);
      if (parsed != null) tokenVersion = parsed * 1000;
    }
    return BackendSession(
      backendId: 'kreta',
      platform: kretaPlatform,
      accountKey: int.tryParse(
        '${payload['kreta:institute_code'].hashCode}${payload['kreta:institute_user_id']}',
      )!,
      studentId:
          int.tryParse(payload['kreta:student_id'] ?? '') ?? // parent only
          int.tryParse(payload['kreta:institute_user_id'])!,
      username: payload['kreta:user_name'],
      institution: payload['kreta:institute_code'],
      idToken: resp.idToken,
      accessToken: resp.accessToken,
      refreshToken: resp.refreshToken,
      // a minute early, just to be safe
      expiresAt: DateTime.now()
          .add(Duration(seconds: resp.expiresIn))
          .subtract(const Duration(minutes: 1)),
      tokenVersion: tokenVersion,
    );
  }

  Future<Response> _postToken(Map<String, String> form) => host.dio.post(
    host.rewriteUrl(KretaLoginEndpoints.tokenGrantUrl),
    options: Options(headers: _formHeaders),
    data: form,
  );

  @override
  Future<BackendSession> refreshSession(BackendSession s) async {
    _log.info(
      'Extending token for user: ${s.username}, institute: ${s.institution}',
    );

    final form = {
      'institute_code': s.institution,
      'refresh_token': s.refreshToken,
      'grant_type': 'refresh_token',
      'client_id': KretaConstants.clientId,
    };

    Exception? lastError;
    for (
      var attempt = 0;
      attempt <= _tokenRefreshRetryDelays.length;
      attempt++
    ) {
      try {
        if (attempt > 0) {
          final delay = _tokenRefreshRetryDelays[attempt - 1];
          _log.info(
            'Token refresh attempt ${attempt + 1}, waiting ${delay}ms...',
          );
          await Future.delayed(Duration(milliseconds: delay));
        }

        final response = await _postToken(form);
        switch (response.statusCode) {
          case 200:
            _log.info('Token extended successfully for user: ${s.username}');
            return sessionFromTokenGrant(
              TokenGrantResponse.fromJson(response.data),
            );
          case 400:
          case 401:
            _log.warning(
              'Token refresh failed (${response.statusCode}) - refresh token invalid for user: ${s.username}',
            );
            throw SessionExpiredException();
          default:
            _log.warning(
              'Token refresh failed (${response.statusCode}) for user: ${s.username}, attempt ${attempt + 1}',
            );
            lastError = Exception(
              'Failed to get access token, response code: ${response.statusCode}',
            );
            continue;
        }
      } on SessionExpiredException {
        rethrow;
      } on DioException catch (e) {
        _log.warning(
          'Token refresh network error for user: ${s.username}, attempt ${attempt + 1}: $e',
        );
        lastError = e;
        continue;
      } catch (e) {
        _log.severe('Token refresh exception for user: ${s.username}: $e');
        lastError = e is Exception ? e : Exception(e.toString());
        continue;
      }
    }

    _log.severe('All token refresh attempts failed for user: ${s.username}');
    throw lastError ?? Exception('Token refresh failed after all retries');
  }

  Future<dynamic> _getJson(BackendSession s, String url) async {
    final Response<dynamic> resp;
    try {
      _log.finest('Sending authenticated request to: $url');
      resp = await host.dio.get(
        host.rewriteUrl(url),
        options: Options(
          method: 'GET',
          headers: {
            'accept': '*/*',
            'user-agent': _userAgent,
            'authorization': 'Bearer ${s.accessToken}',
            'apiKey': '21ff6c25-d1da-4a68-a811-c881a6057463',
          },
          receiveTimeout: const Duration(seconds: 20),
        ),
      );
    } catch (ex) {
      _log.shout(
        'Request to url: $url failed',
        ex.toString(),
        ex is Error ? ex.stackTrace : null,
      );
      rethrow;
    }

    if (resp.statusCode == 401) throw UnauthorizedException();

    final data = resp.data;
    if (resp.statusCode == 200 || resp.statusCode == 201) {
      if (data == null ||
          (data is String && data.isEmpty) ||
          (data is List && data.isEmpty) ||
          (data is Map && data.isEmpty)) {
        _log.warning(
          'API returned ${resp.statusCode} with empty data for: $url - possible stale session',
        );
      }
    } else {
      _log.warning('Invalid response: ${resp.statusCode} $data');
      _log.warning('Headers: ${resp.headers}');
    }
    return data;
  }

  /// Parses and maps each item on its own, so one the DTOs can't read is
  /// skipped instead of failing the whole list
  Future<List<R>> _fetch<D, R>(
    BackendSession s,
    String url,
    D Function(Map<String, dynamic>) parse,
    R? Function(D) map,
  ) async {
    var data = await _getJson(s, url);
    if (data is Map<String, dynamic>) data = [data];
    if (data is! List) return [];

    final records = <R>[];
    for (final item in data.whereType<Map<String, dynamic>>()) {
      try {
        final record = map(parse(item));
        if (record != null) records.add(record);
      } catch (ex) {
        _log.shout('failed to read $D', ex, ex is Error ? ex.stackTrace : null);
        _log.shout('object: $item');
      }
    }
    return records;
  }

  @override
  Future<List<StudentRecord>> fetchStudent(BackendSession s) => _fetch(
    s,
    KretaEndpoints.getStudent(s.institution),
    Student.fromJson,
    KretaMapper.student,
  );

  @override
  Future<List<ClassGroupRecord>> fetchClassGroups(BackendSession s) => _fetch(
    s,
    KretaEndpoints.getClassGroups(s.institution),
    ClassGroup.fromJson,
    KretaMapper.classGroup,
  );

  @override
  Future<List<GradeRecord>> fetchGrades(BackendSession s) => _fetch(
    s,
    KretaEndpoints.getGrades(s.institution),
    Grade.fromJson,
    KretaMapper.grade,
  );

  @override
  Future<List<LessonRecord>> fetchLessons(
    BackendSession s,
    DateTime from,
    DateTime to,
  ) => _fetch(
    s,
    KretaEndpoints.getTimeTable(s.institution, from, to),
    Lesson.fromJson,
    KretaMapper.lesson,
  );

  @override
  Future<List<HomeworkRecord>> fetchHomework(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  }) => _fetch(
    s,
    KretaEndpoints.getHomework(s.institution, from, to),
    Homework.fromJson,
    KretaMapper.homework,
  );

  @override
  Future<List<TestRecord>> fetchTests(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  }) => _fetch(
    s,
    KretaEndpoints.getTests(s.institution, from, to),
    Test.fromJson,
    KretaMapper.test,
  );

  @override
  Future<List<OmissionRecord>> fetchOmissions(BackendSession s) => _fetch(
    s,
    KretaEndpoints.getOmissions(s.institution),
    Omission.fromJson,
    KretaMapper.omission,
  );

  @override
  Future<List<MessageRecord>> fetchNoticeBoard(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  }) => _fetch(
    s,
    KretaEndpoints.getNoticeBoard(s.institution, from, to),
    NoticeBoardItem.fromJson,
    KretaMapper.noticeBoardItem,
  );

  @override
  Future<List<MessageRecord>> fetchNotes(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  }) => _fetch(
    s,
    KretaEndpoints.getInfoBoard(s.institution, from, to),
    InfoBoardItem.fromJson,
    KretaMapper.infoBoardItem,
  );

  @override
  Future<List<SubjectRecord>> fetchSubjects(BackendSession s) => _fetch(
    s,
    KretaEndpoints.getDktSubjects(s.institution),
    DktSubject.fromJson,
    KretaMapper.subject,
  );

  @override
  Future<List<ClassAverageRecord>> fetchClassAverages(
    BackendSession s,
    String educationalOrderUid,
  ) => _fetch(
    s,
    KretaEndpoints.getClassGroupAvg(
      s.institution,
      educationalOrderUid.split(',').first,
    ),
    ClassGroupSubjectAverage.fromJson,
    KretaMapper.classAverage,
  );
}

class _KretaWebLogin implements WebLogin {
  final KretaBackend backend;

  _KretaWebLogin(this.backend);

  @override
  Future<Uri> startUrl(
    String platform, {
    String? username,
    String? institution,
  }) async => Uri.parse(
    backend.host.rewriteUrl(
      username != null && institution != null
          ? KretaLoginEndpoints.kretaLoginUrlRefresh(username, institution)
          : KretaLoginEndpoints.kretaLoginUrl,
    ),
  );

  @override
  Future<bool> isRedirect(Uri uri) async =>
      uri.path == '/ellenorzo-student/prod/oauthredirect';

  @override
  Future<BackendSession> complete(String platform, Uri redirect) async {
    final response = await backend._postToken({
      'code': redirect.queryParameters['code']!,
      'code_verifier': KretaLoginEndpoints.codeVerifier,
      'redirect_uri':
          'https://mobil.e-kreta.hu/ellenorzo-student/prod/oauthredirect',
      'client_id': KretaConstants.clientId,
      'grant_type': 'authorization_code',
    });

    switch (response.statusCode) {
      case 200:
        return KretaBackend.sessionFromTokenGrant(
          TokenGrantResponse.fromJson(response.data),
        );
      case 401:
        throw Exception('Invalid grant');
      default:
        throw Exception(
          'Failed to get access token, response code: ${response.statusCode}',
        );
    }
  }
}

/// KRÉTA's own login has no password grant, only the mock server does
class _KretaPasswordLogin implements PasswordLogin {
  final KretaBackend backend;

  _KretaPasswordLogin(this.backend);

  @override
  Future<BackendSession> login(
    String platform,
    String username,
    String password,
  ) async {
    final response = await backend._postToken({
      'grant_type': 'password',
      'username': username,
      'password': password,
      'client_id': KretaConstants.clientId,
    });

    switch (response.statusCode) {
      case 200:
        return KretaBackend.sessionFromTokenGrant(
          TokenGrantResponse.fromJson(response.data),
        );
      case 401:
        throw Exception('Invalid credentials');
      default:
        throw Exception(
          'Failed to get access token, response code: ${response.statusCode}',
        );
    }
  }
}
