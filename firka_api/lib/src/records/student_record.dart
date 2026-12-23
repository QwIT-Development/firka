import '../identity.dart';

class StudentRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final String name;
  final DateTime birthday;

  StudentRecord({
    required this.uid,
    int? id,
    required this.name,
    required this.birthday,
  }) : id = id ?? stableIdOf(uid);
}
