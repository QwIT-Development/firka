import '../identity.dart';

class HomeworkRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final String teacherName;
  final DateTime dueDate;
  final DateTime startDate;
  final String description;
  final DateTime createdAt;
  final EntityRef subject;
  final EntityRef? classGroup;

  HomeworkRecord({
    required this.uid,
    int? id,
    required this.teacherName,
    required this.dueDate,
    required this.startDate,
    required this.description,
    required this.createdAt,
    required this.subject,
    this.classGroup,
  }) : id = id ?? stableIdOf(uid);
}
