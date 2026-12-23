import '../enums.dart';
import '../identity.dart';

class GradeRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final DateTime recordedAt;
  final DateTime createdAt;
  final EntityRef subject;
  final EntityRef classGroup;
  final String? topic;
  final String typeLabel;
  final String? modeLabel;
  final GradeValueKind valueKind;

  /// The backend's own name of the value kind, for display only
  final String valueLabel;
  final int? numericValue;
  final String textValue;
  final int? weightPercentage;
  final String teacher;
  final GradePeriod period;

  GradeRecord({
    required this.uid,
    int? id,
    required this.recordedAt,
    required this.createdAt,
    required this.subject,
    required this.classGroup,
    this.topic,
    required this.typeLabel,
    this.modeLabel,
    required this.valueKind,
    required this.valueLabel,
    this.numericValue,
    required this.textValue,
    this.weightPercentage,
    required this.teacher,
    required this.period,
  }) : id = id ?? stableIdOf(uid);

  GradeRecord withClassGroup(EntityRef group) => GradeRecord(
    uid: uid,
    id: id,
    recordedAt: recordedAt,
    createdAt: createdAt,
    subject: subject,
    classGroup: group,
    topic: topic,
    typeLabel: typeLabel,
    modeLabel: modeLabel,
    valueKind: valueKind,
    valueLabel: valueLabel,
    numericValue: numericValue,
    textValue: textValue,
    weightPercentage: weightPercentage,
    teacher: teacher,
    period: period,
  );

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'id': id,
    'recordedAt': recordedAt.toUtc().toIso8601String(),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'subject': subject.toJson(),
    'classGroup': classGroup.toJson(),
    'topic': topic,
    'typeLabel': typeLabel,
    'modeLabel': modeLabel,
    'valueKind': valueKind.name,
    'valueLabel': valueLabel,
    'numericValue': numericValue,
    'textValue': textValue,
    'weightPercentage': weightPercentage,
    'teacher': teacher,
    'period': period.name,
  };

  factory GradeRecord.fromJson(Map<String, dynamic> json) => GradeRecord(
    uid: json['uid'] as String,
    id: json['id'] as int,
    recordedAt: DateTime.parse(json['recordedAt'] as String).toLocal(),
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    subject: EntityRef.fromJson(json['subject'] as Map<String, dynamic>),
    classGroup: EntityRef.fromJson(json['classGroup'] as Map<String, dynamic>),
    topic: json['topic'] as String?,
    typeLabel: json['typeLabel'] as String,
    modeLabel: json['modeLabel'] as String?,
    valueKind: GradeValueKind.values.byName(json['valueKind'] as String),
    valueLabel: json['valueLabel'] as String,
    numericValue: json['numericValue'] as int?,
    textValue: json['textValue'] as String,
    weightPercentage: json['weightPercentage'] as int?,
    teacher: json['teacher'] as String,
    period: GradePeriod.values.byName(json['period'] as String),
  );
}
