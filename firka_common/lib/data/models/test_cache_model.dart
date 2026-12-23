import 'package:firka_common/data/models/class_group_cache_model.dart';
import 'package:firka_common/data/models/generic_cache_model.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_api/firka_api.dart';

part 'test_cache_model.g.dart';

@collection
class TestCacheModel extends GenericCacheModel<TestRecord> {
  late String? topic;
  late String method;
  late String teacherName;

  @Backlink(to: "test")
  final lesson = IsarLink<LessonCacheModel>();
  final classGroup = IsarLink<ClassGroupCacheModel>();

  @override
  void apply(CacheContext<TestRecord> ctx) {
    this
      ..topic = ctx.data.topic
      ..method = ctx.data.methodLabel
      ..teacherName = ctx.data.teacherName
      ..createdAt = ctx.data.createdAt
      ..classGroup.unsafeInit(ctx.cacheManager, ctx.data.classGroup);
  }
}
