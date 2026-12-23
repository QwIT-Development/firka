import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/models/class_group_cache_model.dart';
import 'package:firka_common/data/models/generic_cache_model.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:firka_common/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_api/firka_api.dart';

part 'grade_cache_model.g.dart';

@collection
class GradeCacheModel extends GenericCacheModel<GradeRecord> {
  GradeCacheModel();

  String? mode;
  String? topic;
  late String type;

  /// The backend's own name of [valueKind], for display only
  late String valueType;
  @Enumerated(EnumType.name)
  GradeValueKind valueKind = GradeValueKind.other;
  late DateTime writtenAt;
  int? numericValue;
  int? weightPercentage;
  late String textValue;
  late String teacherName;
  @Enumerated(EnumType.name)
  GradePeriod period = GradePeriod.regular;

  /// Set by the app while its demo mode is on: every grade reads as a 1.
  static bool demo = false;

  /// [numericValue] as shown on screen and counted in averages
  int? get shownValue => demo && numericValue != null ? 1 : numericValue;

  /// [textValue] as shown on screen
  String get shownText => demo && numericValue != null ? '1' : textValue;

  final classGroup = IsarLink<ClassGroupCacheModel>();
  final subject = IsarLink<SubjectCacheModel>();

  @override
  void apply(CacheContext<GradeRecord> ctx) {
    this
      ..mode = ctx.data.modeLabel
      ..topic = ctx.data.topic
      ..type = ctx.data.typeLabel
      ..valueType = ctx.data.valueLabel
      ..valueKind = ctx.data.valueKind
      ..writtenAt = ctx.data.recordedAt
      ..numericValue = ctx.data.numericValue
      ..weightPercentage = ctx.data.weightPercentage
      ..textValue = ctx.data.textValue
..teacherName = ctx.data.teacher
      ..period = ctx.data.period
      ..createdAt = ctx.data.createdAt
      ..classGroup.unsafeInit(ctx.cacheManager, ctx.data.classGroup)
      ..subject.init(ctx.cacheManager, ctx.data.subject);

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

  /// Plain JSON for cross-process sync, e.g. Wear OS. The subject link is
  /// flattened to its name.
  Map<String, dynamic> toJson() {
    return {
      'mode': mode,
      'topic': topic,
      'type': type,
      'valueType': valueType,
      'valueKind': valueKind.name,
      'writtenAt': writtenAt.toIso8601String(),
      'numericValue': numericValue,
      'weightPercentage': weightPercentage,
      'textValue': textValue,
      'teacherName': teacherName,
      'subject': subject.value?.name,
    };
  }

  factory GradeCacheModel.fromJson(Map<String, dynamic> json) {
    final grade = GradeCacheModel()
      ..mode = json['mode'] as String?
      ..topic = json['topic'] as String?
      ..type = json['type'] as String
      ..valueType = json['valueType'] as String
      ..valueKind =
          GradeValueKind.values.asNameMap()[json['valueKind']] ??
          GradeValueKind.other
      ..writtenAt = DateTime.parse(json['writtenAt'] as String)
      ..numericValue = json['numericValue'] as int?
      ..weightPercentage = json['weightPercentage'] as int?
      ..textValue = json['textValue'] as String
      ..teacherName = json['teacherName'] as String;
    final subject = json['subject'] as String?;
    if (subject != null) {
      grade.subject.value = SubjectCacheModel()..name = subject;
    }
    return grade;
  }
}
