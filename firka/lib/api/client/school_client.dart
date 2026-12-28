import 'dart:async';
import 'dart:collection';

import 'package:dio/dio.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka_common/data/cache_manager.dart';
import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/models/class_average_cache_model.dart';
import 'package:firka_common/data/models/class_group_cache_model.dart';
import 'package:firka_common/data/models/generic_cache_model.dart';
import 'package:firka_common/data/models/grade_cache_model.dart';
import 'package:firka_common/data/models/homework_cache_model.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/models/message_cache_model.dart';
import 'package:firka_common/data/models/omission_cache_model.dart';
import 'package:firka_common/data/models/student_cache_model.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:firka_common/data/models/test_cache_model.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_api/firka_api.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;

import 'package:firka/app/app_state.dart';
import 'package:firka/core/bloc/toast_cubit.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:firka/core/debug_helper.dart';
import 'package:firka_common/data/isar_writes.dart';
import 'package:firka_common/data/util.dart';
import 'package:firka/services/grade_backup_service.dart';

import 'package:flutter/foundation.dart';

const backoffCount = 4;
const backoffMin = 100;
const backoffStep = 500;

class SchoolClient {
  Future<TokenModel>? _tokenMutexCompleter;
  final CacheManager cache;

  /// Looked up on each use: the plugin behind it can be turned off and on
  /// while the client lives, and the cache stays readable meanwhile
  SchoolBackend get backend => initData.backends.byId(cache.token.backendId);

  final ToastCubit _toastCubit = initData.toastCubit;

  // Serializes writes from independent call sites (renewCache,
  // refreshHomeFeed, etc.) so one can't clobber another's fresher data.
  Future<void> _writeQueue = Future.value();

  Future<T> _enqueueWrite<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeQueue = _writeQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (ex, st) {
        completer.completeError(ex, st);
      }
    });
    return completer.future;
  }

  SchoolClient(TokenModel model) : cache = CacheManager(model);

  bool get needsReauth => _toastCubit.state.type == ActiveToastType.reauth;

  static int lessonStartToMins(LessonCacheModel lesson) {
    return Duration(
      hours: lesson.start.hour,
      minutes: lesson.start.minute,
    ).inMinutes;
  }

  Future<List<LessonCacheModel>> resolveDailyNth(
    List<LessonCacheModel> lessons,
  ) async {
    HashSet<int> lessonsStarts = HashSet();
    lessonsStarts.addAll(
      lessons.where((l) => !l.isEvent()).map(lessonStartToMins),
    );

    List<int> ordered = lessonsStarts.toList()..sort();
    int offset = ordered.indexOf(8 * 60);
    offset = offset == -1 ? 0 : -offset;
    HashMap<int, int> indexed = HashMap.fromEntries(
      ordered.indexed.map((k) => MapEntry(k.$2, k.$1 + 1 + offset)),
    );

    for (LessonCacheModel l in lessons) {
      if (l.isEvent()) {
        continue;
      }

      l.dailyNth ??= indexed[lessonStartToMins(l)];
    }

    return lessons;
  }

  /// Splits [from, to) into the sub-range(s) that don't fall inside
  /// [excludeFrom, excludeTo). Returns [(from, to)] unchanged if there's no
  /// overlap (including when either exclude bound is null).
  static List<(DateTime, DateTime)> _excludingRange(
    DateTime from,
    DateTime to,
    DateTime? excludeFrom,
    DateTime? excludeTo,
  ) {
    if (excludeFrom == null ||
        excludeTo == null ||
        !from.isBefore(excludeTo) ||
        !to.isAfter(excludeFrom)) {
      return [(from, to)];
    }
    final ranges = <(DateTime, DateTime)>[];
    if (from.isBefore(excludeFrom)) ranges.add((from, excludeFrom));
    if (to.isAfter(excludeTo)) ranges.add((excludeTo, to));
    return ranges;
  }

  Future<void> renewTimetable({
    bool wholeYear = false,
    DateTime? skipFrom,
    DateTime? skipTo,
  }) async {
    DateTime now = timeNow();
    DateTime firstDayOfSchool = now.getFirstSchoolDay();
    DateTime firstDayOfNextYear = firstDayOfSchool.copyWith(
      year: firstDayOfSchool.year + 1,
    );
    DateTime? lastDayOfSchool = await cache
        .getEvents()
        .between(
          firstDayOfNextYear.copyWith(month: 6, day: 1),
          firstDayOfNextYear.copyWith(month: 8, day: 1),
        )
        .startProperty()
        .max();

    if (lastDayOfSchool == null ||
        lastDayOfSchool.isBefore(firstDayOfNextYear.copyWith(month: 6))) {
      wholeYear = true;
      lastDayOfSchool = firstDayOfNextYear;
    }

    if (now.isAfter(lastDayOfSchool)) {
      return;
    }

    DateTime from = firstDayOfSchool;
    if (!wholeYear) {
      from =
          (await cache
              .getClassLessons()
              .between(
                firstDayOfSchool,
                timeNow().getMidnight().getMonday().subtract(Duration(days: 7)),
              )
              .startProperty()
              .max()) ??
          firstDayOfSchool;
    }

    DateTime to = lastDayOfSchool;
    if (!wholeYear) {
      to = to.min(timeNow().getMonday().add(Duration(days: 14)));
    }

    DateTime date = from;
    List<Future> requests = [];
    int i = 0;
    int waitAfter = 5;
    while (date.isBefore(to)) {
      DateTime tmpTo = date.add(backend.lessonChunk);
      // Chunk boundaries rarely align with skipFrom/skipTo. Trim the
      // overlap instead of skipping only fully-contained chunks.
      for (final (reqFrom, reqTo) in _excludingRange(
        date,
        tmpTo,
        skipFrom,
        skipTo,
      )) {
        requests.add(getLessons(reqFrom, reqTo));
        i++;
      }
      date = tmpTo;

      if (waitAfter == i) {
        await Future.wait(requests);
        requests = [];
        i = 0;
      }
    }
    await Future.wait(requests);
  }

  Future<void> renewMessages() async {
    DateTime from =
        (await isarInit.messageCacheModels
                .where()
                .sortByCreatedAtDesc()
                .findFirst())
            ?.createdAt ??
        timeNow().getFirstSchoolDay();
    await getNotes(from: from);
    await getNoticeBoard(from: from);
  }

  Future<void>? _initInFlight;

  /// Two `init()` calls close together (initialization.dart + a
  /// reInit-triggered renewCache()) used to run fully concurrently and
  /// interleave writes. Coalesce to one in-flight future.
  Future<void> init() {
    final inFlight = _initInFlight;
    if (inFlight != null) return inFlight;
    final future = _initImpl();
    _initInFlight = future;
    // whenComplete() would return an unawaited derived future, so an
    // error here would get reported as unhandled even though real
    // callers already catch it via the returned `future`.
    future.then(
      (_) => _initInFlight = null,
      onError: (_) => _initInFlight = null,
    );
    return future;
  }

  Future<void> _initImpl() async {
    await getStudent();
    await getClassGroups();
  }

  Future<void>? _renewCacheInFlight;

  /// Multiple call sites trigger renewCache() close together on cold
  /// start; without this a second call re-runs the whole sync concurrently
  /// and can clobber the first's fresher writes.
  Future<void> renewCache({bool reInit = false}) {
    final inFlight = _renewCacheInFlight;
    if (inFlight != null) return inFlight;
    final future = _renewCacheImpl(reInit: reInit);
    _renewCacheInFlight = future;
    // See init()'s comment on why this isn't future.whenComplete(...).
    future.then(
      (_) => _renewCacheInFlight = null,
      onError: (_) => _renewCacheInFlight = null,
    );
    return future;
  }

  Future<void> _renewCacheImpl({bool reInit = false}) async {
    _toastCubit.setActiveToast(.fetching);
    try {
      if (reInit) {
        await init();
      }
      final currentFrom = timeNow().getMonday();
      final currentTo = currentFrom.add(const Duration(days: 14));
      await _runAll([
        () => Future.wait([
          getTests(),
          getHomework(),
          renewMessages(),
          getGrades(),
          getLessons(currentFrom, currentTo),
          getClassAverages(),
        ]),
        () => renewTimetable(skipFrom: currentFrom, skipTo: currentTo),
        // manual link
        getOmissions,
        () => isarWrite(() => cache.resolveTeachers()),
      ]);
      _toastCubit.setActiveToast(.none);
    } catch (e) {
      if (!isSessionExpired(e)) {
        _toastCubit.setActiveToast(.error, e);
      }
    }
  }

  /// Runs every step even if one fails, so one broken list doesn't stop the
  /// rest from refreshing. Throws the first error at the end.
  Future<void> _runAll(List<Future<void> Function()> steps) async {
    (Object, StackTrace)? first;
    for (final step in steps) {
      try {
        await step();
      } catch (e, s) {
        if (isSessionExpired(e)) rethrow;
        first ??= (e, s);
      }
    }
    if (first != null) Error.throwWithStackTrace(first.$1, first.$2);
  }

  /// Runs [action] without the fetching toast. Sets the error toast on failure.
  Future<void> pullRefresh(Future Function() action) async {
    try {
      await action();
    } catch (e) {
      if (!isSessionExpired(e)) {
        _toastCubit.setActiveToast(.error, e);
      }
    }
  }

  /// Refetches everything shown on the home feed (not the full school-year cache).
  Future<void> refreshHomeFeed() async {
    await pullRefresh(() async {
      final weekFrom = timeNow().getMonday();
      final weekTo = weekFrom.add(const Duration(days: 7));
      await _runAll([
        () => Future.wait([
          getStudent(),
          getTests(),
          getHomework(),
          renewMessages(),
          getGrades(),
          getLessons(weekFrom, weekTo),
        ]),
        // manual link
        getOmissions,
        () => isarWrite(() => cache.resolveTeachers()),
      ]);
    });
  }

  /// Fetches lessons in [SchoolBackend.lessonChunk] sized chunks so
  /// [from]..[to] stays under the backend's range limit.
  Future<void> getLessonsCovering(DateTime from, DateTime to) async {
    DateTime date = from;
    final requests = <Future>[];
    while (date.isBefore(to)) {
      final tmpTo = date.add(backend.lessonChunk);
      final end = tmpTo.isAfter(to) ? to : tmpTo;
      requests.add(getLessons(date, end));
      date = tmpTo;
    }
    await Future.wait(requests);
  }

  Future<void> _setReauthFlag() async {
    _toastCubit.setActiveToast(ActiveToastType.reauth);
    debugPrint('[SchoolClient] Reauth flag set');
  }

  Future<TokenModel> _refreshModelWithCrossDeviceLease(
    TokenModel sourceToken,
  ) async {
    return TokenModel.fromSession(
      await backend.refreshSession(sourceToken.toSession()),
    );
  }

  Future<bool> recoverToken() async {
    final now = DateTime.now();
    final localExpiry = cache.token.expiryDate;
    if (localExpiry.isAfter(now.add(const Duration(seconds: 60)))) {
      return true;
    }

    logger.info("[Recovery] Starting central token recovery...");
    logger.info("[Recovery] Step 1: Trying local token refresh...");
    try {
      var tokenModel = await _refreshModelWithCrossDeviceLease(cache.token);

      await isarWrite(
        () => isarInit.writeTxn(() => isarInit.tokenModels.put(tokenModel)),
      );

      cache.token = tokenModel;
      logger.info("[Recovery] Step 1 SUCCESS: Local refresh succeeded");
      return true;
    } catch (e) {
      logger.warning("[Recovery] Step 1 FAILED: Local refresh failed: $e");
    }

    logger.warning("[Recovery] All recovery attempts failed");
    await _setReauthFlag();
    return false;
  }

  Future<bool> refreshTokenProactively() async {
    final now = timeNow();
    final fiveMinutesFromNow = now.add(const Duration(minutes: 5));

    if (cache.token.expiryDate.isBefore(fiveMinutesFromNow)) {
      logger.info(
        "[Proactive] Token expired or expiring soon, starting recovery...",
      );

      final recovered = await recoverToken();
      if (recovered) {
        return true;
      }

      logger.warning("[Proactive] Token recovery failed");
      await _setReauthFlag();
      return false;
    }

    logger.fine(
      "[Proactive] Token still valid until ${cache.token.expiryDate}, no refresh needed",
    );
    return true;
  }

  Future<TokenModel> _lockAndRecoverToken() {
    return _tokenMutexCompleter ??= Future(() async {
      final recovered = await recoverToken();
      if (!recovered) {
        logger.warning(
          "Token recovery failed for user: ${cache.token.username}",
        );
        throw SessionExpiredException();
      }
      return cache.token;
    }).whenComplete(() => _tokenMutexCompleter = null);
  }

  Future<T> _withSession<T>(
    Future<T> Function(BackendSession s) action, {
    bool isRetry = false,
  }) async {
    final token = await _lockAndRecoverToken();
    final usedAccessToken = token.accessToken;
    try {
      return await action(token.toSession());
    } on UnauthorizedException {
      if (isRetry) rethrow;
      logger.info("[AuthRetry] 401, forcing token refresh...");
      if (cache.token.accessToken == usedAccessToken) {
        cache.token.expiryDate = DateTime.now();
      }
      return _withSession(action, isRetry: true);
    }
  }

  Future<List<C>>
  _renewCache<C extends GenericCacheModel<R>, R extends Identifiable>(
    String what,
    Future<List<R>> Function(BackendSession s) fetch,
    C Function() makeCache, {
    int counter = 0,
  }) async {
    try {
      final records = await _withSession(fetch);

      // apply() creates missing subject rows in a sync transaction, so the
      // whole loop queues as one unit — it has no await points of its own.
      final caches = await isarWrite(() {
        final caches = <C>[];
        for (final record in records) {
          try {
            caches.add(
              makeCache()
                ..createdAt = DateTime.now()
                ..cacheKey = cache.genCacheKey(record)
                ..uid = record.uid
                ..apply(CacheContext(cache, record)),
            );
          } catch (ex) {
            logger.shout(
              "failed to make cache $C: ${ex.toString()}",
              ex,
              ex is Error ? ex.stackTrace : null,
            );
            logger.shout("object: ${record.uid}");
            continue;
          }
        }
        return caches;
      });

      return caches;
    } catch (ex) {
      if (isSessionExpired(ex)) {
        rethrow;
      }

      if ((ex is DioException &&
              ex.type != .connectionTimeout &&
              ex.type != .connectionError) &&
          counter < backoffCount) {
        logger.finest("Retrying: $counter / $backoffCount");
        final backoffDelay = backoffMin + (counter * backoffStep);
        logger.finest("Waiting: $backoffDelay");
        await Future.delayed(Duration(milliseconds: backoffDelay));

        return await _renewCache(what, fetch, makeCache, counter: counter + 1);
      }

      logger.finest("request failed: $ex, no cache for: $what");
      rethrow;
    }
  }

  /// Upserts [caches]. Deletes stale rows in [staleScope]. Queued behind
  /// [_writeQueue] — see its doc comment.
  final Set<wit.RecordKind> _syncedKinds = {};
  Timer? _syncedTimer;

  /// A sync saves each kind on its own; plugins hear about them together,
  /// once the saves stop coming
  void _synced(Type model) {
    final kind = switch (model) {
      const (StudentCacheModel) => wit.RecordKind.student,
      const (ClassGroupCacheModel) => wit.RecordKind.classGroups,
      const (GradeCacheModel) => wit.RecordKind.grades,
      const (LessonCacheModel) => wit.RecordKind.lessons,
      const (HomeworkCacheModel) => wit.RecordKind.homework,
      const (TestCacheModel) => wit.RecordKind.tests,
      const (OmissionCacheModel) => wit.RecordKind.omissions,
      const (MessageCacheModel) => wit.RecordKind.messages,
      const (SubjectCacheModel) => wit.RecordKind.subjects,
      const (ClassAverageCacheModel) => wit.RecordKind.classAverages,
      _ => null,
    };
    if (kind == null) return;
    _syncedKinds.add(kind);
    _syncedTimer?.cancel();
    _syncedTimer = Timer(const Duration(seconds: 2), () {
      final kinds = _syncedKinds.toList();
      _syncedKinds.clear();
      unawaited(
        initData.plugins.dispatch(DataSyncedHook(cache.token.key, kinds)),
      );
    });
  }

  Future<List<C>> _save<C extends GenericCacheModel<R>, R extends Identifiable>(
    List<C> caches, [
    QueryBuilder<C, C, QAfterFilterCondition>? staleScope,
  ]) {
    return _enqueueWrite(() => _saveImpl(caches, staleScope));
  }

  Future<List<C>>
  _saveImpl<C extends GenericCacheModel<R>, R extends Identifiable>(
    List<C> caches,
    QueryBuilder<C, C, QAfterFilterCondition>? staleScope,
  ) async {
    // Must stay sync: the async putAll has no saveLinks parameter, so it
    // writes the rows without their IsarLinks and the cache reads back empty.
    await isarWrite(() {
      isarInit.writeTxnSync(() {
        if (staleScope != null) {
          final freshKeys = caches.map((c) => c.cacheKey).toSet();
          final staleIds = staleScope
              .findAllSync()
              .map((c) => c.cacheKey)
              .where((key) => !freshKeys.contains(key))
              .toList();
          isarInit.collection<C>().deleteAllSync(staleIds);
        }
        isarInit.collection<C>().putAllSync(caches);
      });
    });
    initData.homeRefreshCubit.requestRefresh();
    _synced(C);
    return caches;
  }

  Future<List<ClassAverageCacheModel>> getClassAverages() async {
    String? educationalOrderUid = isarInit.classGroupCacheModels
        .filter()
        .group(cache.isCurrentClassGroup)
        .findFirstSync()
        ?.educationalOrderUid;

    if (educationalOrderUid == null) {
      logger.warning("Not found class group for current student");
      return [];
    }

    return await _renewCache(
      'class averages',
      (s) => backend.fetchClassAverages(s, educationalOrderUid),
      ClassAverageCacheModel.new,
    ).then(_save);
  }

  Future<StudentCacheModel> getStudent() async {
    final list = await _renewCache(
      'student',
      backend.fetchStudent,
      StudentCacheModel.new,
    ).then(_save);
    if (list.isNotEmpty) {
      return list.first;
    }
    final existing = cache.findStudentOrNull();
    if (existing != null) {
      logger.warning(
        "getStudent returned empty, falling back to cached student",
      );
      return existing;
    }
    throw StateError(
      "No student data returned from ${backend.displayName} and no cached student found",
    );
  }

  Future<List<ClassGroupCacheModel>> getClassGroups() async {
    final list = await _renewCache(
      'class groups',
      backend.fetchClassGroups,
      ClassGroupCacheModel.new,
    ).then(_save);
    if (list.isNotEmpty) {
      return list;
    }
    final existing = isarInit.classGroupCacheModels
        .filter()
        .group(cache.isCurrentClassGroup)
        .findAllSync();
    if (existing.isNotEmpty) {
      logger.warning(
        "getClassGroups returned empty, falling back to cached class groups",
      );
      return existing;
    }
    return list;
  }

  Future<List<MessageCacheModel>> getNoticeBoard({
    DateTime? from,
    DateTime? to,
  }) async {
    return await _renewCache(
      'notice board',
      (s) => backend.fetchNoticeBoard(s, from: from, to: to),
      MessageCacheModel.new,
    ).then(_save);
  }

  Future<List<MessageCacheModel>> getNotes({
    DateTime? from,
    DateTime? to,
  }) async {
    return await _renewCache(
      'notes',
      (s) => backend.fetchNotes(s, from: from, to: to),
      MessageCacheModel.new,
    ).then(_save);
  }

  Future<List<GradeCacheModel>> getGrades() async {
    return await _renewCache(
      'grades',
      (s) async =>
          GradeBackupService.withSaved(cache, await backend.fetchGrades(s)),
      GradeCacheModel.new,
    ).then((caches) => _save(caches, cache.getGrades()));
  }

  Future<List<HomeworkCacheModel>> getHomework({
    DateTime? from,
    DateTime? to,
  }) async {
    if (from == null && to == null) {
      from = timeNow().getFirstSchoolDay();
    }
    return await _renewCache(
      'homework',
      (s) => backend.fetchHomework(s, from: from, to: to),
      HomeworkCacheModel.new,
    ).then((caches) => _save(caches, cache.getHomeworks()));
  }

  /// Wipes and replaces every cached lesson in [from]..[to], no Uid diffing.
  Future<List<LessonCacheModel>> _replaceTimetableRange(
    DateTime from,
    DateTime to,
    List<LessonCacheModel> caches,
  ) async {
    late int existingCount;
    late int deletedCount;
    await isarWrite(() {
      isarInit.writeTxnSync(() {
        // NOT between(from, to): it's inclusive of `to`'s whole day, but
        // `to` here is exclusive (matches what was actually fetched) — the
        // inclusive version deleted a day beyond what `caches` covers.
        final scope = cache.getTimeTable().and().startBetween(
          from.getMidnight(),
          to.getMidnight(),
          includeUpper: false,
        );
        existingCount = scope.countSync();
        deletedCount = scope.deleteAllSync();
        isarInit.lessonCacheModels.putAllSync(caches);
      });
    });
    _synced(LessonCacheModel);

    logger.fine(
      "[RenewCache] _replaceTimetableRange $from..$to: "
      "existing=$existingCount deleted=$deletedCount inserting=${caches.length}",
    );
    initData.homeRefreshCubit.requestRefresh();
    return caches;
  }

  /// Automatically aligns requests to start at Monday and end at Sunday.
  /// Queued behind [_writeQueue] so overlapping ranges can't race.
  Future<List<LessonCacheModel>> getLessons(DateTime from, DateTime to) {
    return _enqueueWrite(() => _getLessonsImpl(from, to));
  }

  Future<List<LessonCacheModel>> _getLessonsImpl(
    DateTime from,
    DateTime to,
  ) async {
    assert(from.difference(to).inDays < 30);
    List<LessonCacheModel> caches;
    try {
      caches = await _renewCache(
        'timetable $from..$to',
        (s) => backend.fetchLessons(s, from, to),
        LessonCacheModel.new,
      ).then(resolveDailyNth);
    } catch (ex) {
      if (isSessionExpired(ex)) {
        rethrow;
      }
      // fall back to cache instead of losing the range
      logger.warning(
        "[Timetable] failed to refresh $from..$to, falling back to cache: $ex",
      );
      return cache.getTimeTable().and().between(from, to).findAllSync()
        ..sort((a, b) => a.start.compareTo(b.start));
    }

    return (await _replaceTimetableRange(from, to, caches))
      ..sort((a, b) => a.start.compareTo(b.start));
  }

  Future<List<TestCacheModel>> getTests({DateTime? from, DateTime? to}) async {
    return await _renewCache(
      'tests',
      (s) => backend.fetchTests(s, from: from, to: to),
      TestCacheModel.new,
    ).then(
      (caches) => _save(
        caches,
        isarInit.testCacheModels.filter().classGroup(cache.isCurrentClassGroup),
      ),
    );
  }

  Future<List<OmissionCacheModel>> getOmissions() async {
    return (await _renewCache(
        'omissions',
        backend.fetchOmissions,
        OmissionCacheModel.new,
      ).then(
        (caches) => _save(
          caches,
          isarInit.omissionCacheModels.filter().classGroup(
            cache.isCurrentClassGroup,
          ),
        ),
      ))
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<List<SubjectCacheModel>> getSubjects() async {
    return await _renewCache(
      'subjects',
      backend.fetchSubjects,
      SubjectCacheModel.new,
    ).then(_save);
  }
}

bool isSessionExpired(Object ex) => ex is SessionExpiredException;
