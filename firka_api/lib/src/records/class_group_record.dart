import '../identity.dart';

class ClassGroupRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final String name;
  final bool isActive;

  /// The student's own class, not a group within it
  final bool isClass;

  /// The backend's own label, for display only
  final String rawType;
  final String educationalOrderUid;
  final String educationalOrderName;
  final String educationalOrderDescription;

  ClassGroupRecord({
    required this.uid,
    int? id,
    required this.name,
    required this.isActive,
    required this.isClass,
    required this.rawType,
    required this.educationalOrderUid,
    required this.educationalOrderName,
    required this.educationalOrderDescription,
  }) : id = id ?? stableIdOf(uid);
}
