import '../enums.dart';
import '../identity.dart';

class LessonRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final DateTime start;
  final DateTime end;
  final int? dailyNth;
  final int? yearlyNth;
  final String name;
  final String? topic;
  final String? roomName;
  final LessonKind kind;
  final bool cancelled;

  /// The backend's own labels, for display only
  final String rawState;
  final String rawType;
  final String? teacher;
  final String? substituteTeacher;
  final DateTime modifiedAt;
  final EntityRef? classGroup;
  final EntityRef? subject;
  final EntityRef? test;
  final EntityRef? homework;

  LessonRecord({
    required this.uid,
    int? id,
    required this.start,
    required this.end,
    this.dailyNth,
    this.yearlyNth,
    required this.name,
    this.topic,
    this.roomName,
    required this.kind,
    required this.cancelled,
    required this.rawState,
    required this.rawType,
    this.teacher,
    this.substituteTeacher,
    required this.modifiedAt,
    this.classGroup,
    this.subject,
    this.test,
    this.homework,
  }) : id = id ?? stableIdOf(uid);
}
