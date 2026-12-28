import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/models/generic_cache_model.dart';
import 'package:firka_common/data/models/student_cache_model.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:firka_common/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_api/firka_api.dart';

part 'class_average_cache_model.g.dart';

@collection
class ClassAverageCacheModel extends GenericCacheModel<ClassAverageRecord> {
  late float classAverage;
  late float studentAverage;

  final subject = IsarLink<SubjectCacheModel>();
  final student = IsarLink<StudentCacheModel>();

  @override
  void apply(CacheContext<ClassAverageRecord> ctx) {
    this
      ..classAverage = ctx.data.classAverage
      ..studentAverage = ctx.data.studentAverage
      ..subject.init(ctx.cacheManager, ctx.data.subject)
      ..student.value = ctx.cacheManager.findStudent();

    if (subject.value == null) {
      isarInit.writeTxnSync(() {
        subject.value = SubjectCacheModel()
          ..cacheKey = ctx.cacheManager.genCacheKey(ctx.data.subject)
          ..uid = ctx.data.subject.uid
          ..name = ctx.data.subject.name
          ..createdAt = DateTime.now();
        isarInit.subjectCacheModels.putSync(subject.value!);
      });
    }
  }
}
