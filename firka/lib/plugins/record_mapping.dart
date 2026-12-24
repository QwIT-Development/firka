import 'package:firka_api/firka_api.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;

/// firka_api records to and from the WIT records plugins exchange. WIT
/// records carry no id: it is recomputed from the uid, unless a legacy
/// EntityRef brings one.

DateTime _fromMs(int ms) => DateTime.fromMillisecondsSinceEpoch(ms);

T _enumByName<T extends Enum>(List<T> values, String name) =>
    values.byName(name);

wit.EntityRef? refToWit(EntityRef? r) {
  if (r == null) return null;
  return wit.EntityRef(uid: r.uid, id: _witId(r.uid, r.id), name: r.name);
}

EntityRef? refFromWit(wit.EntityRef? r) =>
    r == null ? null : EntityRef(r.uid, id: r.id, name: r.name);

wit.Session sessionToWit(BackendSession s) => wit.Session(
  backendId: s.backendId,
  platform: s.platform,
  accountKey: s.accountKey,
  studentId: s.studentId,
  username: s.username,
  institution: s.institution,
  idToken: s.idToken,
  accessToken: s.accessToken,
  refreshToken: s.refreshToken,
  expiresAt: s.expiresAt.millisecondsSinceEpoch,
  tokenVersion: s.tokenVersion,
);

/// [legacyCacheSalt] comes from the backend's manifest, not the plugin's
/// answer
BackendSession sessionFromWit(wit.Session s, {required bool legacyCacheSalt}) =>
    BackendSession(
      backendId: s.backendId,
      platform: s.platform,
      accountKey: s.accountKey,
      studentId: s.studentId,
      username: s.username,
      institution: s.institution,
      idToken: s.idToken,
      accessToken: s.accessToken,
      refreshToken: s.refreshToken,
      expiresAt: _fromMs(s.expiresAt),
      tokenVersion: s.tokenVersion,
      legacyCacheSalt: legacyCacheSalt,
    );

/// No [from] means no range. No [to] means no upper bound.
wit.TimeRange? rangeToWit(DateTime? from, DateTime? to) => from == null
    ? null
    : wit.TimeRange(
        start: from.millisecondsSinceEpoch,
        end: to?.millisecondsSinceEpoch,
      );

extension StudentRecordToWit on StudentRecord {
  wit.StudentRecord toWit() => wit.StudentRecord(
    uid: uid,
    id: _witId(uid, id),
    name: name,
    birthday: _ms(birthday),
  );
}

extension ClassGroupRecordToWit on ClassGroupRecord {
  wit.ClassGroupRecord toWit() => wit.ClassGroupRecord(
    uid: uid,
    id: _witId(uid, id),
    name: name,
    isActive: isActive,
    isClass: isClass,
    rawType: rawType,
    educationalOrderUid: educationalOrderUid,
    educationalOrderName: educationalOrderName,
    educationalOrderDescription: educationalOrderDescription,
  );
}

extension LessonRecordToWit on LessonRecord {
  wit.LessonRecord toWit() => wit.LessonRecord(
    uid: uid,
    id: _witId(uid, id),
    start: _ms(start),
    end: _ms(end),
    dailyNth: dailyNth,
    yearlyNth: yearlyNth,
    name: name,
    topic: topic,
    roomName: roomName,
    kind: wit.LessonKind.values.byName(kind.name),
    cancelled: cancelled,
    rawState: rawState,
    rawType: rawType,
    teacher: teacher,
    substituteTeacher: substituteTeacher,
    modifiedAt: _ms(modifiedAt),
    classGroup: refToWit(classGroup),
    subject: refToWit(subject),
    test: refToWit(test),
    homework: refToWit(homework),
  );
}

extension GradeRecordToWit on GradeRecord {
  wit.GradeRecord toWit() => wit.GradeRecord(
    uid: uid,
    id: _witId(uid, id),
    recordedAt: _ms(recordedAt),
    createdAt: _ms(createdAt),
    subject: refToWit(subject)!,
    classGroup: refToWit(classGroup)!,
    topic: topic,
    typeLabel: typeLabel,
    modeLabel: modeLabel,
    valueKind: wit.GradeValueKind.values.byName(valueKind.name),
    valueLabel: valueLabel,
    numericValue: numericValue,
    textValue: textValue,
    weightPercentage: weightPercentage,
    teacher: teacher,
    period: wit.GradePeriod.values.byName(period.name),
  );
}

extension HomeworkRecordToWit on HomeworkRecord {
  wit.HomeworkRecord toWit() => wit.HomeworkRecord(
    uid: uid,
    id: _witId(uid, id),
    teacherName: teacherName,
    dueDate: _ms(dueDate),
    startDate: _ms(startDate),
    description: description,
    createdAt: _ms(createdAt),
    subject: refToWit(subject)!,
    classGroup: refToWit(classGroup),
  );
}

extension TestRecordToWit on TestRecord {
  wit.TestRecord toWit() => wit.TestRecord(
    uid: uid,
    id: _witId(uid, id),
    topic: topic,
    methodLabel: methodLabel,
    teacherName: teacherName,
    createdAt: _ms(createdAt),
    classGroup: refToWit(classGroup),
  );
}

extension OmissionRecordToWit on OmissionRecord {
  wit.OmissionRecord toWit() => wit.OmissionRecord(
    uid: uid,
    id: _witId(uid, id),
    lateMins: lateMins,
    state: wit.OmissionState.values.byName(state.name),
    teacherName: teacherName,
    proofTypeLabel: proofTypeLabel,
    createdAt: _ms(createdAt),
    classGroup: refToWit(classGroup),
    lessonStart: _ms(lessonStart),
    lessonEnd: _ms(lessonEnd),
  );
}

extension MessageRecordToWit on MessageRecord {
  wit.MessageRecord toWit() => wit.MessageRecord(
    uid: uid,
    id: _witId(uid, id),
    author: author,
    title: title,
    contentHtml: contentHtml,
    contentText: contentText,
    createdAt: _ms(createdAt),
    validFrom: validFrom == null ? null : _ms(validFrom!),
    validTo: validTo == null ? null : _ms(validTo!),
    itemCreatedAt: itemCreatedAt == null ? null : _ms(itemCreatedAt!),
    kind: wit.MessageKind.values.byName(kind.name),
    rawType: rawType,
  );
}

extension SubjectRecordToWit on SubjectRecord {
  wit.SubjectRecord toWit() =>
      wit.SubjectRecord(uid: uid, id: _witId(uid, id), name: name);
}

extension ClassAverageRecordToWit on ClassAverageRecord {
  wit.ClassAverageRecord toWit() => wit.ClassAverageRecord(
    uid: uid,
    id: _witId(uid, id),
    subject: refToWit(subject)!,
    classAverage: classAverage,
    studentAverage: studentAverage,
  );
}

int _ms(DateTime t) => t.millisecondsSinceEpoch;

/// Only ids a backend chose itself cross over; the rest the other side
/// derives from the uid the same way
int? _witId(String uid, int id) => id == stableIdOf(uid) ? null : id;

wit.StudentRecord studentFromWit(wit.StudentRecord r) =>
    wit.StudentRecord.fromJson(r.toJson());

extension WitStudentRecord on wit.StudentRecord {
  StudentRecord get toApi =>
      StudentRecord(uid: uid, id: id, name: name, birthday: _fromMs(birthday));
}

extension WitClassGroupRecord on wit.ClassGroupRecord {
  ClassGroupRecord get toApi => ClassGroupRecord(
    uid: uid,
    id: id,
    name: name,
    isActive: isActive,
    isClass: isClass,
    rawType: rawType,
    educationalOrderUid: educationalOrderUid,
    educationalOrderName: educationalOrderName,
    educationalOrderDescription: educationalOrderDescription,
  );
}

extension WitLessonRecord on wit.LessonRecord {
  LessonRecord get toApi => LessonRecord(
    uid: uid,
    id: id,
    start: _fromMs(start),
    end: _fromMs(end),
    dailyNth: dailyNth,
    yearlyNth: yearlyNth,
    name: name,
    topic: topic,
    roomName: roomName,
    kind: _enumByName(LessonKind.values, kind.name),
    cancelled: cancelled,
    rawState: rawState,
    rawType: rawType,
    teacher: teacher,
    substituteTeacher: substituteTeacher,
    modifiedAt: _fromMs(modifiedAt),
    classGroup: refFromWit(classGroup),
    subject: refFromWit(subject),
    test: refFromWit(test),
    homework: refFromWit(homework),
  );
}

extension WitGradeRecord on wit.GradeRecord {
  GradeRecord get toApi => GradeRecord(
    uid: uid,
    id: id,
    recordedAt: _fromMs(recordedAt),
    createdAt: _fromMs(createdAt),
    subject: refFromWit(subject)!,
    classGroup: refFromWit(classGroup)!,
    topic: topic,
    typeLabel: typeLabel,
    modeLabel: modeLabel,
    valueKind: _enumByName(GradeValueKind.values, valueKind.name),
    valueLabel: valueLabel,
    numericValue: numericValue,
    textValue: textValue,
    weightPercentage: weightPercentage,
    teacher: teacher,
    period: _enumByName(GradePeriod.values, period.name),
  );
}

extension WitHomeworkRecord on wit.HomeworkRecord {
  HomeworkRecord get toApi => HomeworkRecord(
    uid: uid,
    id: id,
    teacherName: teacherName,
    dueDate: _fromMs(dueDate),
    startDate: _fromMs(startDate),
    description: description,
    createdAt: _fromMs(createdAt),
    subject: refFromWit(subject)!,
    classGroup: refFromWit(classGroup),
  );
}

extension WitTestRecord on wit.TestRecord {
  TestRecord get toApi => TestRecord(
    uid: uid,
    id: id,
    topic: topic,
    methodLabel: methodLabel,
    teacherName: teacherName,
    createdAt: _fromMs(createdAt),
    classGroup: refFromWit(classGroup),
  );
}

extension WitOmissionRecord on wit.OmissionRecord {
  OmissionRecord get toApi => OmissionRecord(
    uid: uid,
    id: id,
    lateMins: lateMins,
    state: _enumByName(OmissionState.values, state.name),
    teacherName: teacherName,
    proofTypeLabel: proofTypeLabel,
    createdAt: _fromMs(createdAt),
    classGroup: refFromWit(classGroup),
    lessonStart: _fromMs(lessonStart),
    lessonEnd: _fromMs(lessonEnd),
  );
}

extension WitMessageRecord on wit.MessageRecord {
  MessageRecord get toApi => MessageRecord(
    uid: uid,
    id: id,
    author: author,
    title: title,
    contentHtml: contentHtml,
    contentText: contentText,
    createdAt: _fromMs(createdAt),
    validFrom: validFrom == null ? null : _fromMs(validFrom!),
    validTo: validTo == null ? null : _fromMs(validTo!),
    itemCreatedAt: itemCreatedAt == null ? null : _fromMs(itemCreatedAt!),
    kind: _enumByName(MessageKind.values, kind.name),
    rawType: rawType,
  );
}

extension WitSubjectRecord on wit.SubjectRecord {
  SubjectRecord get toApi => SubjectRecord(uid: uid, id: id, name: name);
}

extension WitClassAverageRecord on wit.ClassAverageRecord {
  ClassAverageRecord get toApi => ClassAverageRecord(
    uid: uid,
    id: id,
    subject: refFromWit(subject)!,
    classAverage: classAverage,
    studentAverage: studentAverage,
  );
}

/// One firka_api record as the WIT row of its kind
Object recordToWit(Identifiable r) => switch (r) {
  final StudentRecord r => r.toWit(),
  final ClassGroupRecord r => r.toWit(),
  final LessonRecord r => r.toWit(),
  final GradeRecord r => r.toWit(),
  final HomeworkRecord r => r.toWit(),
  final TestRecord r => r.toWit(),
  final OmissionRecord r => r.toWit(),
  final MessageRecord r => r.toWit(),
  final SubjectRecord r => r.toWit(),
  final ClassAverageRecord r => r.toWit(),
  _ => throw ArgumentError.value(r, 'r', 'is not a school record'),
};

/// The firka_api records of a backend reply or a school-data write
List<T> recordsFromWit<T extends Identifiable>(Records records) => [
  for (final row in records.rows)
    switch (row) {
          final wit.StudentRecord r => r.toApi,
          final wit.ClassGroupRecord r => r.toApi,
          final wit.LessonRecord r => r.toApi,
          final wit.GradeRecord r => r.toApi,
          final wit.HomeworkRecord r => r.toApi,
          final wit.TestRecord r => r.toApi,
          final wit.OmissionRecord r => r.toApi,
          final wit.MessageRecord r => r.toApi,
          final wit.SubjectRecord r => r.toApi,
          final wit.ClassAverageRecord r => r.toApi,
          _ => throw FormatException('unknown record row ${row.runtimeType}'),
        }
        as T,
];
