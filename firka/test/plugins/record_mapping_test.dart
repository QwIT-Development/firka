import 'dart:convert';

import 'package:firka/plugins/record_mapping.dart';
import 'package:firka_api/firka_api.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:flutter_test/flutter_test.dart';

final t0 = DateTime.utc(2026, 1, 5, 8, 30);
final t1 = t0.add(const Duration(minutes: 45));
final subject = EntityRef('subject-1', name: 'Matematika');
final group = EntityRef('group-1', name: '11.A');

/// One sample of each record kind, in [kinds] order
final samples = <Identifiable>[
  StudentRecord(uid: 'student-1', name: 'Kovács Anna', birthday: t0),
  ClassGroupRecord(
    uid: 'class-1',
    name: '11.A',
    isActive: true,
    isClass: true,
    rawType: 'Osztaly',
    educationalOrderUid: 'eo-1',
    educationalOrderName: '11. évfolyam',
    educationalOrderDescription: '11.',
  ),
  LessonRecord(
    uid: 'lesson-1',
    start: t0,
    end: t1,
    dailyNth: 2,
    yearlyNth: 40,
    name: 'Matematika',
    topic: 'Függvények',
    roomName: '12',
    kind: LessonKind.lesson,
    cancelled: false,
    rawState: 'Naplozott',
    rawType: 'Tanora',
    teacher: 'Kiss Tanár',
    substituteTeacher: 'Nagy Tanár',
    modifiedAt: t1,
    classGroup: group,
    subject: subject,
    test: EntityRef('test-1', name: 'Dolgozat'),
  ),
  GradeRecord(
    uid: 'grade-1',
    recordedAt: t1,
    createdAt: t0,
    subject: subject,
    classGroup: group,
    topic: 'Derékszögű háromszög',
    typeLabel: 'Írásbeli rövid',
    modeLabel: 'Alapképzés',
    valueKind: GradeValueKind.numeric,
    valueLabel: 'Kettes (2)',
    numericValue: 2,
    textValue: '2',
    weightPercentage: 100,
    teacher: 'Kiss Tanár',
    period: GradePeriod.halfYear,
  ),
  HomeworkRecord(
    uid: 'hw-1',
    teacherName: 'Kiss Tanár',
    dueDate: t1,
    startDate: t0,
    description: 'Feladatok 12/a',
    createdAt: t0,
    subject: subject,
  ),
  TestRecord(
    uid: 'test-1',
    topic: 'Derékszögű háromszög',
    methodLabel: 'Írásbeli',
    teacherName: 'Kiss Tanár',
    createdAt: t0,
    classGroup: group,
  ),
  OmissionRecord(
    uid: 'om-1',
    lateMins: 10,
    state: OmissionState.pending,
    teacherName: 'Kiss Tanár',
    proofTypeLabel: 'Szülői',
    createdAt: t0,
    lessonStart: t0,
    lessonEnd: t1,
  ),
  MessageRecord(
    uid: 'msg-1',
    author: 'Kiss Tanár',
    title: 'Kirándulás',
    contentHtml: '<p>Szolnok</p>',
    createdAt: t0,
    validTo: t1,
    kind: MessageKind.noticeBoard,
    rawType: 'Felhivas',
  ),
  SubjectRecord(uid: 'subject-1', name: 'Matematika'),
  ClassAverageRecord(
    uid: 'avg-1',
    subject: subject,
    classAverage: 3.42,
    studentAverage: 4.5,
  ),
];

final kinds = [
  wit.RecordKind.student,
  wit.RecordKind.classGroups,
  wit.RecordKind.lessons,
  wit.RecordKind.grades,
  wit.RecordKind.homework,
  wit.RecordKind.tests,
  wit.RecordKind.omissions,
  wit.RecordKind.messages,
  wit.RecordKind.subjects,
  wit.RecordKind.classAverages,
];

int ms(DateTime t) => t.millisecondsSinceEpoch;

/// Every field of a record; refs by uid, times as the UTC milliseconds the
/// WIT side carries
Map<String, Object?> fieldsOf(Object r) => switch (r) {
  final StudentRecord r => {'uid': r.uid, 'name': r.name, 't': ms(r.birthday)},
  final ClassGroupRecord r => {
    'uid': r.uid,
    'name': r.name,
    'a': r.isActive,
    'b': r.isClass,
    'c': r.rawType,
    'd': r.educationalOrderUid,
    'e': r.educationalOrderName,
    'f': r.educationalOrderDescription,
  },
  final LessonRecord r => {
    'uid': r.uid,
    'start': ms(r.start),
    'end': ms(r.end),
    'dailyNth': r.dailyNth,
    'yearlyNth': r.yearlyNth,
    'name': r.name,
    'topic': r.topic,
    'roomName': r.roomName,
    'kind': r.kind,
    'cancelled': r.cancelled,
    'rawState': r.rawState,
    'rawType': r.rawType,
    'teacher': r.teacher,
    'sub': r.substituteTeacher,
    'modifiedAt': ms(r.modifiedAt),
    'classGroup': r.classGroup?.uid,
    'subject': r.subject?.uid,
    'test': r.test?.uid,
    'homework': r.homework?.uid,
  },
  final GradeRecord r => {
    'uid': r.uid,
    'recordedAt': ms(r.recordedAt),
    'createdAt': ms(r.createdAt),
    'subject': r.subject.uid,
    'classGroup': r.classGroup.uid,
    'topic': r.topic,
    'typeLabel': r.typeLabel,
    'modeLabel': r.modeLabel,
    'valueKind': r.valueKind,
    'valueLabel': r.valueLabel,
    'numericValue': r.numericValue,
    'textValue': r.textValue,
    'weightPercentage': r.weightPercentage,
    'teacher': r.teacher,
    'period': r.period,
  },
  final HomeworkRecord r => {
    'uid': r.uid,
    'teacher': r.teacherName,
    'due': ms(r.dueDate),
    'start': ms(r.startDate),
    'desc': r.description,
    'createdAt': ms(r.createdAt),
    'subject': r.subject.uid,
    'classGroup': r.classGroup?.uid,
  },
  final TestRecord r => {
    'uid': r.uid,
    'topic': r.topic,
    'method': r.methodLabel,
    'teacher': r.teacherName,
    'createdAt': ms(r.createdAt),
    'classGroup': r.classGroup?.uid,
  },
  final OmissionRecord r => {
    'uid': r.uid,
    'late': r.lateMins,
    'state': r.state,
    'teacher': r.teacherName,
    'proof': r.proofTypeLabel,
    'createdAt': ms(r.createdAt),
    'classGroup': r.classGroup?.uid,
    'lessonStart': ms(r.lessonStart),
    'lessonEnd': ms(r.lessonEnd),
  },
  final MessageRecord r => {
    'uid': r.uid,
    'author': r.author,
    'title': r.title,
    'html': r.contentHtml,
    'text': r.contentText,
    'createdAt': ms(r.createdAt),
    'validFrom': r.validFrom == null ? null : ms(r.validFrom!),
    'validTo': r.validTo == null ? null : ms(r.validTo!),
    'itemCreatedAt': r.itemCreatedAt == null ? null : ms(r.itemCreatedAt!),
    'kind': r.kind,
    'rawType': r.rawType,
  },
  final SubjectRecord r => {'uid': r.uid, 'name': r.name},
  final ClassAverageRecord r => {
    'uid': r.uid,
    'subject': r.subject.uid,
    'classAverage': r.classAverage,
    'studentAverage': r.studentAverage,
  },
  _ => throw StateError('unhandled ${r.runtimeType}'),
};

void main() {
  for (final (i, sample) in samples.indexed) {
    test(
      '${sample.runtimeType} survives firka_api → WIT → JSON → firka_api',
      () {
        final packed = jsonDecode(
          jsonEncode(Records(kinds[i], [recordToWit(sample)]).toJson()),
        );
        final back = recordsFromWit<Identifiable>(
          Records.fromJson(packed),
        ).single;

        expect(back.runtimeType, sample.runtimeType);
        expect(fieldsOf(back), fieldsOf(sample));
        expect(back.id, sample.id);
      },
    );
  }

  test('a start without an end is an open range, not no range', () {
    final from = DateTime.utc(2026, 9, 1);
    final range = wit.TimeRange.fromJson(
      jsonDecode(jsonEncode(rangeToWit(from, null)!.toJson())),
    );
    expect(range.start, from.millisecondsSinceEpoch);
    expect(range.end, isNull);
    expect(rangeToWit(null, from), isNull);
  });

  test('a ref whose id differs from the hash of its uid keeps that id', () {
    final legacy = EntityRef('legacy', id: 7, name: 'x');
    final back = refFromWit(
      wit.EntityRef.fromJson(
        jsonDecode(jsonEncode(refToWit(legacy)!.toJson())),
      ),
    )!;
    expect(back.id, 7);
    expect(back.name, 'x');
    // and one that is just the hash is not sent as an id
    expect(refToWit(EntityRef('plain'))!.id, isNull);
  });

  test('a record whose id differs from the hash of its uid keeps that id', () {
    // KRÉTA's student uid "100" is the account's student id 100, which the
    // current student is looked up by
    final student = StudentRecord(
      uid: '100',
      id: 100,
      name: 'Kovács Anna',
      birthday: t0,
    );
    final packed = jsonDecode(
      jsonEncode(
        Records(wit.RecordKind.student, [recordToWit(student)]).toJson(),
      ),
    );
    final back = recordsFromWit<StudentRecord>(Records.fromJson(packed)).single;
    expect(back.id, 100);
    expect((recordToWit(samples.first) as wit.StudentRecord).id, isNull);
  });

  test('Session survives a JSON round trip', () {
    final s = BackendSession(
      backendId: 'app.example.school',
      platform: 'school/main',
      accountKey: 123456,
      studentId: 42,
      username: 'student',
      institution: 'SCHOOL',
      accessToken: 'a',
      refreshToken: 'r',
      tokenVersion: 1700000000000,
      expiresAt: t0,
    );
    final back = sessionFromWit(
      wit.Session.fromJson(jsonDecode(jsonEncode(sessionToWit(s).toJson()))),
      legacyCacheSalt: true,
    );

    expect(back.legacyCacheSalt, isTrue);
    expect(back.backendId, 'app.example.school');
    expect(back.platform, 'school/main');
    expect(back.accountKey, 123456);
    expect(back.studentId, 42);
    expect(back.username, 'student');
    expect(back.institution, 'SCHOOL');
    expect(back.idToken, '');
    expect(back.accessToken, 'a');
    expect(back.refreshToken, 'r');
    expect(back.tokenVersion, 1700000000000);
    expect(back.expiresAt.millisecondsSinceEpoch, ms(t0));
  });

  test('a record without a tokenVersion comes back without one', () {
    final s = BackendSession(
      backendId: 'b',
      platform: 'b/main',
      accountKey: 1,
      studentId: 1,
      username: 'u',
      institution: 'i',
      accessToken: 'a',
      refreshToken: 'r',
      expiresAt: t0,
    );
    expect(
      sessionFromWit(sessionToWit(s), legacyCacheSalt: false).tokenVersion,
      isNull,
    );
  });

  test('recordToWit rejects what is not a school record', () {
    expect(() => recordToWit(_NotARecord()), throwsArgumentError);
  });
}

class _NotARecord implements Identifiable {
  @override
  int get id => 0;

  @override
  String get uid => 'x';
}
