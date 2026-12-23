import '../enums.dart';
import '../identity.dart';

class OmissionRecord implements Identifiable {
  @override
  final String uid;
  @override
  final int id;
  final int? lateMins;
  final OmissionState state;
  final String teacherName;
  final String? proofTypeLabel;
  final DateTime createdAt;
  final EntityRef? classGroup;

  /// The missed lesson is found in the timetable by these
  final DateTime lessonStart;
  final DateTime lessonEnd;

  OmissionRecord({
    required this.uid,
    int? id,
    this.lateMins,
    required this.state,
    required this.teacherName,
    this.proofTypeLabel,
    required this.createdAt,
    this.classGroup,
    required this.lessonStart,
    required this.lessonEnd,
  }) : id = id ?? stableIdOf(uid);
}
