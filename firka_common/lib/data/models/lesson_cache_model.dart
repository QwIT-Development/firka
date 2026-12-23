import 'package:firka_common/core/extensions.dart';
import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/models/class_group_cache_model.dart';
import 'package:firka_common/data/models/generic_cache_model.dart';
import 'package:firka_common/data/models/homework_cache_model.dart';
import 'package:firka_common/data/models/omission_cache_model.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:firka_common/data/models/test_cache_model.dart';
import 'package:firka_common/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_api/firka_api.dart';
import 'package:firka_common/core/icon_helper.dart';
import 'package:firka_common/core/subject_overrides.dart';

part 'lesson_cache_model.g.dart';

@collection
class LessonCacheModel extends GenericCacheModel<LessonRecord> {
  LessonCacheModel();

  String? uid;
  @Index()
  late DateTime start;
  late DateTime end;
  int? dailyNth; // null = event
  int? yearlyNth; // null = event
  late String name;
  String? topic;
  String? roomName; // null = event
  @Enumerated(EnumType.name)
  LessonKind kind = LessonKind.lesson;
  bool cancelled = false;

  /// The backend's own labels, for display only
  late String state;
  late String type;
  String? teacher;
  String? substituteTeacher;

  final homework = IsarLink<HomeworkCacheModel>();
  final subject = IsarLink<SubjectCacheModel>(); // null = event
  final test = IsarLink<TestCacheModel>();
  final classGroup = IsarLink<ClassGroupCacheModel>(); // null = whole class

  @Backlink(to: "lesson")
  final omission = IsarLink<OmissionCacheModel>();

  @override
  void apply(CacheContext<LessonRecord> ctx) {
    this
            ..start = ctx.data.start
      ..end = ctx.data.end
      ..dailyNth = ctx.data.dailyNth
      ..yearlyNth = ctx.data.yearlyNth
      ..kind = ctx.data.kind
      ..cancelled = ctx.data.cancelled
      ..state = ctx.data.rawState
      ..teacher = ctx.data.teacher
      ..substituteTeacher = ctx.data.substituteTeacher
      ..name = ctx.data.name
      ..topic = ctx.data.topic
      ..roomName = ctx.data.roomName
      ..type = ctx.data.rawType
      ..createdAt = ctx.data.modifiedAt
      ..classGroup.init(ctx.cacheManager, ctx.data.classGroup)
      ..subject.init(ctx.cacheManager, ctx.data.subject);

    if (subject.value == null && ctx.data.subject != null) {
      isarInit.writeTxnSync(() {
        subject.value = SubjectCacheModel()
          ..cacheKey = ctx.cacheManager.genCacheKey(ctx.data.subject!)
          ..uid = ctx.data.subject!.uid
          ..name = ctx.data.subject!.name
          ..createdAt = DateTime.now();
        isarInit.subjectCacheModels.putSync(subject.value!);
      });
    }

    test.init(ctx.cacheManager, ctx.data.test);
    homework.init(ctx.cacheManager, ctx.data.homework);

    if (classGroup.value == null) {
      classGroup.value =
          isarInit.classGroupCacheModels
              .filter()
              .group(ctx.cacheManager.isCurrentClassGroup)
              .and()
              .isClassEqualTo(true)
              .findFirstSync() ??
          isarInit.classGroupCacheModels
              .filter()
              .group(ctx.cacheManager.isCurrentClassGroup)
              .findFirstSync();
    }
  }

  bool isEvent() {
    return kind == LessonKind.event;
  }

  /// Set on the watch from [toJson], which has no subject overrides to
  /// work these out from
  @ignore
  bool excused = false;
  @ignore
  ClassIcon? icon;

  /// Unattached for lessons built in memory, like the watch's or a preview's
  SubjectCacheModel? get _attachedSubject =>
      subject.isAttached ? subject.loadAndGet() : null;

  /// Plain JSON for cross-process sync, e.g. Wear OS. The test link is
  /// flattened to its topic and method, and the student's renames, icon and
  /// excusal of the subject are applied, as the watch has no overrides.
  Map<String, dynamic> toJson() {
    final shown = _attachedSubject;
    return {
      'uid': uid,
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
      'dailyNth': dailyNth,
      'yearlyNth': yearlyNth,
      'name': shown?.override?.name ?? name,
      'topic': topic,
      'roomName': roomName,
      'state': state,
      'type': type,
      'kind': kind.name,
      'cancelled': cancelled,
      'teacher': teacher == null
          ? null
          : shown?.displayTeacher(teacher!) ?? teacher,
      'substituteTeacher': substituteTeacher,
      'test': test.value == null
          ? null
          : {'topic': test.value!.topic, 'method': test.value!.method},
      'icon': (shown?.displayIcon ?? icon)?.name,
      'excused': isExcused,
    };
  }

  factory LessonCacheModel.fromJson(Map<String, dynamic> json) {
    final lesson = LessonCacheModel()
      ..uid = json['uid'] as String?
      ..start = DateTime.parse(json['start'] as String)
      ..end = DateTime.parse(json['end'] as String)
      ..dailyNth = json['dailyNth'] as int?
      ..yearlyNth = json['yearlyNth'] as int?
      ..name = json['name'] as String
      ..topic = json['topic'] as String?
      ..roomName = json['roomName'] as String?
      ..state = json['state'] as String
      ..type = json['type'] as String
      ..kind = LessonKind.values.asNameMap()[json['kind']] ?? LessonKind.lesson
      ..cancelled = json['cancelled'] as bool? ?? false
      ..teacher = json['teacher'] as String?
      ..substituteTeacher = json['substituteTeacher'] as String?
      ..excused = json['excused'] as bool? ?? false
      ..icon = ClassIcon.values.asNameMap()[json['icon']];
    final test = json['test'] as Map?;
    if (test != null) {
      lesson.test.value = TestCacheModel()
        ..topic = test['topic'] as String?
        ..method = test['method'] as String;
    }
    return lesson;
  }
}

extension LessonCancelledExtension on LessonCacheModel {
  bool get isCancelled => kind == LessonKind.free || cancelled;
}

extension LessonExcusalExtension on LessonCacheModel {
  /// The student set this lesson as excused in its subject's settings
  bool get isExcused =>
      excused || (_attachedSubject?.override?.excusal?.covers(start) ?? false);
}

typedef AfterQBFilter<OBJ> = QueryBuilder<OBJ, OBJ, QAfterFilterCondition>;
typedef QBFilter<OBJ> = QueryBuilder<OBJ, OBJ, QFilterCondition>;

extension LessonFilterExtension on QBFilter<LessonCacheModel> {
  AfterQBFilter<LessonCacheModel> events() {
    return kindEqualTo(LessonKind.event);
  }

  AfterQBFilter<LessonCacheModel> between(DateTime fromDate, DateTime toDate) {
    return startBetween(
      fromDate.getMidnight(),
      toDate.getMidnight().add(Duration(days: 1)),
      includeUpper: false,
    );
  }

  AfterQBFilter<LessonCacheModel> on(DateTime date) {
    return between(date, date);
  }
}
