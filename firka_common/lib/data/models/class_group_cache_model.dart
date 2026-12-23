import 'package:firka_common/data/models/generic_cache_model.dart';
import 'package:firka_common/data/models/student_cache_model.dart';
import 'package:firka_common/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_api/firka_api.dart';

part 'class_group_cache_model.g.dart';

@collection
class ClassGroupCacheModel extends GenericCacheModel<ClassGroupRecord> {
  late String name;
  late bool isActive;

  /// The student's own class, not a group within it
  bool isClass = false;

  /// The backend's own label, for display only
  late String type;
  late String educationalOrderUid;
  late String educationalOrderName;
  late String educationalOrderDescription;

  final student = IsarLink<StudentCacheModel>();

  @override
  void apply(CacheContext<ClassGroupRecord> ctx) {
    this
      ..name = ctx.data.name
      ..isActive = ctx.data.isActive
      ..isClass = ctx.data.isClass
      ..type = ctx.data.rawType
      ..educationalOrderUid = ctx.data.educationalOrderUid
      ..educationalOrderName = ctx.data.educationalOrderName
      ..educationalOrderDescription = ctx.data.educationalOrderDescription
      ..student.value = ctx.cacheManager.findStudent();
  }
}
