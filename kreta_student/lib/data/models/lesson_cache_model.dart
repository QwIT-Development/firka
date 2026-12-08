import 'package:kreta_student/consts.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka_common/data/database.dart';
import 'package:kreta_student/data/models/class_group_cache_model.dart';
import 'package:kreta_student/data/models/generic_cache_model.dart';
import 'package:kreta_student/data/models/homework_cache_model.dart';
import 'package:kreta_student/data/models/omission_cache_model.dart';
import 'package:kreta_student/data/models/subject_cache_model.dart';
import 'package:kreta_student/data/models/test_cache_model.dart';
import 'package:kreta_student/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:kreta_student/kreta_student.dart';
import 'package:kreta_common/kreta_common.dart';

part 'lesson_cache_model.g.dart';

@collection
class LessonCacheModel extends GenericCacheModel<Lesson> {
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
  void apply(CacheContext<Lesson> ctx) {
    this
      ..uid = ctx.data.uid
      ..start = ctx.data.start
      ..end = ctx.data.end
      ..dailyNth = ctx.data.lessonNumber
      ..yearlyNth = ctx.data.lessonSeqNumber
      ..state = ctx.data.state.name
      ..teacher = ctx.data.teacher
      ..substituteTeacher = ctx.data.substituteTeacher
      ..name = ctx.data.name
      ..topic = ctx.data.theme
      ..roomName = ctx.data.roomName
      ..type = ctx.data.type.name
      ..createdAt = ctx.data.lastModifiedAt
      ..classGroup.init(ctx.cacheManager, ctx.data.classGroup)
      ..subject.init(ctx.cacheManager, ctx.data.subject);

    if (subject.value == null && ctx.data.subject != null) {
      isarInit.writeTxnSync(() {
        subject.value = SubjectCacheModel()
          ..cacheKey = ctx.cacheManager.genCacheKey(ctx.data.subject!)
          ..name = ctx.data.subject!.name
          ..createdAt = DateTime.now();
        isarInit.subjectCacheModels.putSync(subject.value!);
      });
    }

    if (ctx.data.assessmentUid != null) {
      test.init(ctx.cacheManager, UidObj(uid: ctx.data.assessmentUid!));
    }

    if (ctx.data.homeworkUid != null) {
      homework.init(ctx.cacheManager, UidObj(uid: ctx.data.homeworkUid!));
    }

    if (classGroup.value == null) {
      classGroup.value =
          isarInit.classGroupCacheModels
              .filter()
              .group(ctx.cacheManager.isCurrentClassGroup)
              .and()
              .typeEqualTo("Osztaly")
              .findFirstSync() ??
          isarInit.classGroupCacheModels
              .filter()
              .group(ctx.cacheManager.isCurrentClassGroup)
              .findFirstSync();
    }
  }

  bool isEvent() {
    return type == TimetableConsts.event;
  }

  /// Set on the watch by the sync JSON, which has no subject overrides to
  /// work these out from
  @ignore
  bool excused = false;
  @ignore
  String? iconName;

  /// Unattached for lessons built in memory, like the watch's or a preview's
  @ignore
  SubjectCacheModel? get attachedSubject =>
      subject.isAttached ? subject.loadAndGet() : null;
}

extension LessonCancelledExtension on LessonCacheModel {
  /// Kréta has no cancelled flag: "UresOra" lessons and states containing
  /// "elmarad" both mean the lesson does not happen.
  bool get isCancelled =>
      type == 'UresOra' || state.toLowerCase().contains('elmarad');
}

typedef AfterQBFilter<OBJ> = QueryBuilder<OBJ, OBJ, QAfterFilterCondition>;
typedef QBFilter<OBJ> = QueryBuilder<OBJ, OBJ, QFilterCondition>;

extension LessonFilterExtension on QBFilter<LessonCacheModel> {
  AfterQBFilter<LessonCacheModel> events() {
    return typeEqualTo(TimetableConsts.event);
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
