import '../identity.dart';

class TestRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final String? topic;
  final String methodLabel;
  final String teacherName;
  final DateTime createdAt;
  final EntityRef? classGroup;

  TestRecord({
    required this.uid,
    int? id,
    this.topic,
    required this.methodLabel,
    required this.teacherName,
    required this.createdAt,
    this.classGroup,
  }) : id = id ?? stableIdOf(uid);
}
