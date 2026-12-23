import 'login.dart';
import 'records/class_average_record.dart';
import 'records/class_group_record.dart';
import 'records/grade_record.dart';
import 'records/homework_record.dart';
import 'records/lesson_record.dart';
import 'records/message_record.dart';
import 'records/omission_record.dart';
import 'records/student_record.dart';
import 'records/subject_record.dart';
import 'records/test_record.dart';
import 'session.dart';

/// A school system Firka can get a student's data from.
abstract class SchoolBackend {
  /// Stored on every account of this backend, so it never changes
  String get id;

  String get displayName;

  /// What the user can log in to; never empty
  List<LoginPlatform> get platforms;

  /// The longest range [fetchLessons] accepts
  Duration get lessonChunk;

  WebLogin? get webLogin;

  PasswordLogin? get passwordLogin;

  Future<BackendSession> refreshSession(BackendSession s);

  /// Grades in the form Firka cached them from this backend before backends
  /// were pluggable, as a JSON list. Grades that can't be read are left out.
  Future<List<GradeRecord>> legacyGrades(String json);

  Future<List<StudentRecord>> fetchStudent(BackendSession s);

  Future<List<ClassGroupRecord>> fetchClassGroups(BackendSession s);

  Future<List<GradeRecord>> fetchGrades(BackendSession s);

  Future<List<LessonRecord>> fetchLessons(
    BackendSession s,
    DateTime from,
    DateTime to,
  );

  Future<List<HomeworkRecord>> fetchHomework(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  });

  Future<List<TestRecord>> fetchTests(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  });

  Future<List<OmissionRecord>> fetchOmissions(BackendSession s);

  Future<List<MessageRecord>> fetchNoticeBoard(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  });

  Future<List<MessageRecord>> fetchNotes(
    BackendSession s, {
    DateTime? from,
    DateTime? to,
  });

  Future<List<SubjectRecord>> fetchSubjects(BackendSession s);

  Future<List<ClassAverageRecord>> fetchClassAverages(
    BackendSession s,
    String educationalOrderUid,
  );
}
