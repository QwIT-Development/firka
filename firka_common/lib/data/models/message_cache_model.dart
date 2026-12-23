import 'package:firka_common/data/models/generic_cache_model.dart';
import 'package:firka_common/data/models/student_cache_model.dart';
import 'package:firka_common/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_api/firka_api.dart';

part 'message_cache_model.g.dart';

@collection
class MessageCacheModel extends GenericCacheModel<MessageRecord> {
  String? uid;
  late String author;
  late String title;
  late String contentHtml;
  String? contentText;
  DateTime? validFrom;
  DateTime? validTo;
  DateTime? itemCreatedAt;

  /// The backend's own label, for display only
  String? type;
  @Enumerated(EnumType.name)
  MessageKind kind = MessageKind.note;

  final student = IsarLink<StudentCacheModel>();

  @override
  void apply(CacheContext<MessageRecord> ctx) {
    this
      ..uid = ctx.data.uid
      ..author = ctx.data.author
      ..title = ctx.data.title
      ..createdAt = ctx.data.createdAt
      ..contentHtml = ctx.data.contentHtml
      ..contentText = ctx.data.contentText
      ..validFrom = ctx.data.validFrom
      ..validTo = ctx.data.validTo
      ..itemCreatedAt = ctx.data.itemCreatedAt
      ..type = ctx.data.rawType
      ..kind = ctx.data.kind
      ..student.value = ctx.cacheManager.findStudent();
  }
}
