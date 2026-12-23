import '../identity.dart';

class ClassAverageRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final EntityRef subject;
  final double classAverage;
  final double studentAverage;

  ClassAverageRecord({
    required this.uid,
    int? id,
    required this.subject,
    required this.classAverage,
    required this.studentAverage,
  }) : id = id ?? stableIdOf(uid);
}
