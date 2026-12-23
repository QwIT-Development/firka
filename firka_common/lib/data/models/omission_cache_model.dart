import 'package:firka_common/data/models/class_group_cache_model.dart';
import 'package:firka_common/data/models/generic_cache_model.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_api/firka_api.dart';

part 'omission_cache_model.g.dart';

@collection
class OmissionCacheModel extends GenericCacheModel<OmissionRecord> {
  int? lateMins;
  @Enumerated(EnumType.name)
  late OmissionState state;
  late String teacherName;
  String? proofType;

  final lesson = IsarLink<LessonCacheModel>();
  final classGroup = IsarLink<ClassGroupCacheModel>();

  @override
  void apply(CacheContext<OmissionRecord> ctx) {
    this
      ..lateMins = ctx.data.lateMins
      ..state = ctx.data.state
      ..teacherName = ctx.data.teacherName
      ..proofType = ctx.data.proofTypeLabel
      ..createdAt = ctx.data.createdAt
      ..classGroup.unsafeInit(ctx.cacheManager, ctx.data.classGroup);
    lesson.value = ctx.cacheManager
        .getTimeTable()
        .startEqualTo(ctx.data.lessonStart)
        .and()
        .endEqualTo(ctx.data.lessonEnd)
        .findFirstSync();
  }
}
