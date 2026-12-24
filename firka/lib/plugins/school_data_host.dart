import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/plugins/record_mapping.dart';
import 'package:firka_common/data/cache_manager.dart';
import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/isar_writes.dart';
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
import "package:firka_common/data/models/test_cache_model.dart";
import "package:firka_common/data/models/token_model.dart";
import 'package:firka_common/data/util.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:firka_api/firka_api.dart';
import 'package:isar_community/isar.dart';

/// Serves a plugin's `school-data` call from the Isar caches. The runtime
/// already checked `data.read.<kind>` / `data.write.<kind>`. A null account is
/// the active one. Reads return the records, writes return null.
Future<Records?> handleSchoolData(String pluginId, SchoolDataCall call) async {
  final token = call.account == null
      ? Settings.getSelectedToken()
      : isarInit.tokenModels.getSync(call.account!);
  if (token == null) {
    throw PluginHostException(wit.HostErrorNotFound('account ${call.account}'));
  }
  final cache = CacheManager(token);
  switch (call) {
    case SchoolDataRead(:final kind, :final range):
      return Records(kind, [
        for (final r in _read(cache, kind, range)) recordToWit(r),
      ]);
    case SchoolDataUpsert(:final records):
      await _upsert(cache, records);
    case SchoolDataDelete(:final kind, :final uids):
      await _delete(cache, kind, uids);
  }
  return null;
}

/// Rows cached before plugins have no uid, so a plugin could not name them
/// back; the next sync refills them.
bool _named(GenericCacheModel m) => m.uid != null;

/// A cache row as the ref records point with. genCacheKey is a xor with the
/// account's salt, so the original id comes back the same way.
EntityRef? _ref(CacheManager cache, GenericCacheModel? m) {
  final uid = m?.uid;
  if (m == null || uid == null) return null;
  return EntityRef(
    uid,
    id: m.cacheKey ^ cache.token.cacheSalt,
    name: switch (m) {
      final SubjectCacheModel m => m.name,
      final ClassGroupCacheModel m => m.name,
      _ => '',
    },
  );
}

M? _linked<M extends GenericCacheModel>(IsarLink<M> link) {
  if (!link.isAttached) return null;
  if (!link.isLoaded) link.loadSync();
  return link.value;
}

/// [from, to) as the WIT range means it; no range is every row
Iterable<T> _inRange<T>(
  List<T> rows,
  DateTime Function(T) at,
  wit.TimeRange? r,
) {
  if (r == null) return rows;
  final from = DateTime.fromMillisecondsSinceEpoch(r.start);
  final end = r.end;
  final to = end == null ? null : DateTime.fromMillisecondsSinceEpoch(end);
  return rows.where((row) {
    final t = at(row);
    return !t.isBefore(from) && (to == null || t.isBefore(to));
  });
}

ClassGroupRecord _classGroup(ClassGroupCacheModel m) => ClassGroupRecord(
  uid: m.uid!,
  name: m.name,
  isActive: m.isActive,
  isClass: m.isClass,
  rawType: m.type,
  educationalOrderUid: m.educationalOrderUid,
  educationalOrderName: m.educationalOrderName,
  educationalOrderDescription: m.educationalOrderDescription,
);

List<Identifiable> _read(
  CacheManager cache,
  wit.RecordKind kind,
  wit.TimeRange? r,
) {
  final groups = isarInit.classGroupCacheModels
      .filter()
      .group(cache.isCurrentClassGroup)
      .findAllSync();
  final classGroup = groups.isEmpty ? null : _ref(cache, groups.first);
  switch (kind) {
    case wit.RecordKind.student:
      final s = cache.findStudentOrNull();
      return [
        if (s != null && _named(s))
          StudentRecord(uid: s.uid!, name: s.name, birthday: s.birthday),
      ];
    case wit.RecordKind.classGroups:
      return [
        for (final m in groups)
          if (_named(m)) _classGroup(m),
      ];
    case wit.RecordKind.grades:
      return [
        for (final m in cache.getGrades().findAllSync())
          if (_named(m) && _ref(cache, _linked(m.subject)) != null)
            GradeRecord(
              uid: m.uid!,
              recordedAt: m.writtenAt,
              createdAt: m.createdAt,
              subject: _ref(cache, _linked(m.subject))!,
              classGroup: _ref(cache, _linked(m.classGroup)) ?? classGroup!,
              topic: m.topic,
              typeLabel: m.type,
              modeLabel: m.mode,
              valueKind: m.valueKind,
              valueLabel: m.valueType,
              numericValue: m.numericValue,
              textValue: m.textValue,
              weightPercentage: m.weightPercentage,
              teacher: m.teacherName,
              period: m.period,
            ),
      ];
    case wit.RecordKind.lessons:
      return [
        for (final m in _inRange(
          cache.getTimeTable().findAllSync(),
          (l) => l.start,
          r,
        ))
          if (_named(m))
            LessonRecord(
              uid: m.uid!,
              start: m.start,
              end: m.end,
              dailyNth: m.dailyNth,
              yearlyNth: m.yearlyNth,
              name: m.name,
              topic: m.topic,
              roomName: m.roomName,
              kind: m.kind,
              cancelled: m.cancelled,
              rawState: m.state,
              rawType: m.type,
              teacher: m.teacher,
              substituteTeacher: m.substituteTeacher,
              modifiedAt: m.createdAt,
              classGroup: _ref(cache, _linked(m.classGroup)),
              subject: _ref(cache, _linked(m.subject)),
              test: _ref(cache, _linked(m.test)),
              homework: _ref(cache, _linked(m.homework)),
            ),
      ];
    case wit.RecordKind.homework:
      return [
        for (final m in _inRange(
          cache.getHomeworks().findAllSync(),
          (h) => h.dueDate,
          r,
        ))
          if (_named(m) && _ref(cache, _linked(m.subject)) != null)
            HomeworkRecord(
              uid: m.uid!,
              teacherName: m.teacherName,
              dueDate: m.dueDate,
              startDate: m.startDate,
              description: m.description,
              createdAt: m.createdAt,
              subject: _ref(cache, _linked(m.subject))!,
              classGroup: _ref(cache, _linked(m.classGroup)),
            ),
      ];
    case wit.RecordKind.tests:
      return [
        for (final m in _inRange(
          cache.getTests().findAllSync(),
          (t) => t.createdAt,
          r,
        ))
          if (_named(m))
            TestRecord(
              uid: m.uid!,
              topic: m.topic,
              methodLabel: m.method,
              teacherName: m.teacherName,
              createdAt: m.createdAt,
              classGroup: _ref(cache, _linked(m.classGroup)),
            ),
      ];
    case wit.RecordKind.omissions:
      return [
        for (final m in cache.getOmissions().findAllSync())
          if (_named(m) && _linked(m.lesson) != null)
            OmissionRecord(
              uid: m.uid!,
              lateMins: m.lateMins,
              state: m.state,
              teacherName: m.teacherName,
              proofTypeLabel: m.proofType,
              createdAt: m.createdAt,
              classGroup: _ref(cache, _linked(m.classGroup)),
              lessonStart: _linked(m.lesson)!.start,
              lessonEnd: _linked(m.lesson)!.end,
            ),
      ];
    case wit.RecordKind.messages:
      return [
        for (final m in _inRange(
          cache.getMessages().findAllSync(),
          (x) => x.createdAt,
          r,
        ))
          if (_named(m))
            MessageRecord(
              uid: m.uid!,
              author: m.author,
              title: m.title,
              contentHtml: m.contentHtml,
              contentText: m.contentText,
              createdAt: m.createdAt,
              validFrom: m.validFrom,
              validTo: m.validTo,
              itemCreatedAt: m.itemCreatedAt,
              kind: m.kind,
              rawType: m.type ?? '',
            ),
      ];
    case wit.RecordKind.subjects:
      return [
        for (final m in cache.getSubjects().findAllSync())
          if (_named(m)) SubjectRecord(uid: m.uid!, name: m.name),
      ];
    case wit.RecordKind.classAverages:
      return [
        for (final m in cache.getClassAverages().findAllSync())
          if (_named(m) && _ref(cache, _linked(m.subject)) != null)
            ClassAverageRecord(
              uid: m.uid!,
              subject: _ref(cache, _linked(m.subject))!,
              classAverage: m.classAverage,
              studentAverage: m.studentAverage,
            ),
      ];
  }
}

/// The same steps as SchoolClient's sync: apply the record, then put the
/// rows with their links. Stays sync so the links are saved.
Future<void> _store<R extends Identifiable, C extends GenericCacheModel<R>>(
  CacheManager cache,
  List<R> records,
  C Function() make,
) => isarWrite(() {
  final caches = [
    for (final r in records)
      make()
        ..createdAt = DateTime.now()
        ..cacheKey = cache.genCacheKey(r)
        ..uid = r.uid
        ..apply(CacheContext(cache, r)),
  ];
  isarInit.writeTxnSync(() => isarInit.collection<C>().putAllSync(caches));
  initData.homeRefreshCubit.requestRefresh();
});

Future<void> _upsert(CacheManager cache, Records records) =>
    switch (records.kind) {
      wit.RecordKind.student => _store(
        cache,
        recordsFromWit<StudentRecord>(records),
        StudentCacheModel.new,
      ),
      wit.RecordKind.classGroups => _store(
        cache,
        recordsFromWit<ClassGroupRecord>(records),
        ClassGroupCacheModel.new,
      ),
      wit.RecordKind.grades => _store(
        cache,
        recordsFromWit<GradeRecord>(records),
        GradeCacheModel.new,
      ),
      wit.RecordKind.lessons => _store(
        cache,
        recordsFromWit<LessonRecord>(records),
        LessonCacheModel.new,
      ),
      wit.RecordKind.homework => _store(
        cache,
        recordsFromWit<HomeworkRecord>(records),
        HomeworkCacheModel.new,
      ),
      wit.RecordKind.tests => _store(
        cache,
        recordsFromWit<TestRecord>(records),
        TestCacheModel.new,
      ),
      wit.RecordKind.omissions => _store(
        cache,
        recordsFromWit<OmissionRecord>(records),
        OmissionCacheModel.new,
      ),
      wit.RecordKind.messages => _store(
        cache,
        recordsFromWit<MessageRecord>(records),
        MessageCacheModel.new,
      ),
      wit.RecordKind.subjects => _store(
        cache,
        recordsFromWit<SubjectRecord>(records),
        SubjectCacheModel.new,
      ),
      wit.RecordKind.classAverages => _store(
        cache,
        recordsFromWit<ClassAverageRecord>(records),
        ClassAverageCacheModel.new,
      ),
    };

/// Deletes only within the account's own rows: a cache key is the uid's
/// hash xored with the institution's salt, which another account shares.
void _wipe<C extends GenericCacheModel>(List<C> rows, Set<int> keys) {
  isarInit.writeTxnSync(() {
    isarInit.collection<C>().deleteAllSync([
      for (final r in rows)
        if (keys.contains(r.cacheKey)) r.cacheKey,
    ]);
  });
}

Future<void> _delete(
  CacheManager cache,
  wit.RecordKind kind,
  List<String> uids,
) {
  final keys = {for (final u in uids) stableIdOf(u) ^ cache.token.cacheSalt};
  final groups = isarInit.classGroupCacheModels.filter().group(
    cache.isCurrentClassGroup,
  );
  return isarWrite(
    () => switch (kind) {
      wit.RecordKind.student => _wipe(
        isarInit.studentCacheModels
            .filter()
            .group(cache.isCurrentStudent)
            .findAllSync(),
        keys,
      ),
      wit.RecordKind.classGroups => _wipe(groups.findAllSync(), keys),
      wit.RecordKind.grades => _wipe(cache.getGrades().findAllSync(), keys),
      wit.RecordKind.lessons => _wipe(cache.getTimeTable().findAllSync(), keys),
      wit.RecordKind.homework => _wipe(
        cache.getHomeworks().findAllSync(),
        keys,
      ),
      wit.RecordKind.tests => _wipe(cache.getTests().findAllSync(), keys),
      wit.RecordKind.omissions => _wipe(
        cache.getOmissions().findAllSync(),
        keys,
      ),
      wit.RecordKind.messages => _wipe(cache.getMessages().findAllSync(), keys),
      wit.RecordKind.subjects => _wipe(cache.getSubjects().findAllSync(), keys),
      wit.RecordKind.classAverages => _wipe(
        cache.getClassAverages().findAllSync(),
        keys,
      ),
    },
  );
}
