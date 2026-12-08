import 'package:kreta_student/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:kreta_common/kreta_common.dart';

class GenericCacheModel<T extends Identifiable> {
  late Id cacheKey;
  late DateTime createdAt;

  void apply(CacheContext<T> data) {}
}
