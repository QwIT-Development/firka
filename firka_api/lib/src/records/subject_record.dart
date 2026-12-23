import '../identity.dart';

class SubjectRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final String name;

  SubjectRecord({required this.uid, int? id, required this.name})
    : id = id ?? stableIdOf(uid);
}
