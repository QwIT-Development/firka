import 'package:kreta_student/data/models/generic_cache_model.dart';
import 'package:kreta_student/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:kreta_student/kreta_student.dart';

part 'student_cache_model.g.dart';

@collection
class StudentCacheModel extends GenericCacheModel<Student> {
  late String name;
  late DateTime birthday;

  @override
  void apply(CacheContext<Student> ctx) {
    this
      ..name = ctx.data.name
      ..birthday = ctx.data.birthdate;
  }
}
