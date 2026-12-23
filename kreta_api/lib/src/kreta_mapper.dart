import 'package:firka_api/firka_api.dart';

import 'model/class_group.dart';
import 'model/dkt_subject.dart';
import 'model/generic.dart';
import 'model/grade.dart';
import 'model/homework.dart';
import 'model/notice_board.dart';
import 'model/omission.dart';
import 'model/student.dart';
import 'model/subject.dart';
import 'model/test.dart';
import 'model/timetable.dart';

/// Turns KRÉTA's DTOs into records. Every id is passed on as the DTO has it,
/// so rows cached before records existed keep their keys.
class KretaMapper {
  static LessonKind lessonKind(String typeName) => switch (typeName) {
    'TanevRendjeEsemeny' => LessonKind.event,
    'UresOra' => LessonKind.free,
    _ => LessonKind.lesson,
  };

  /// KRÉTA has no cancelled flag, a lesson that won't happen has a state
  /// with "elmarad" in it
  static bool lessonCancelled(String stateName) =>
      stateName.toLowerCase().contains('elmarad');

  /// Drops the day KRÉTA appends to an event's name
  static String simplifyEventName(String name) => name
      .replaceAll(' (Nem órarendi nap)', '')
      .replaceAll(' (Hétfő)', '')
      .replaceAll(' (Kedd)', '')
      .replaceAll(' (Szerda)', '')
      .replaceAll(' (Csütörtök)', '')
      .replaceAll(' (Péntek)', '')
      .replaceAll(' (Szombat)', '')
      .replaceAll(' (Vasárnap)', '');

  static GradeValueKind gradeValueKind(String valueTypeName) =>
      switch (valueTypeName) {
        'Osztalyzat' => GradeValueKind.numeric,
        'Szazalekos' => GradeValueKind.percentage,
        _ => GradeValueKind.other,
      };

  static GradePeriod gradePeriod(String typeName) {
    if (typeName.contains('evvegi')) return GradePeriod.yearEnd;
    if (typeName.contains('felevi')) return GradePeriod.halfYear;
    return GradePeriod.regular;
  }

  static bool isClassGroup(String type) => type == 'Osztaly';

  static MessageKind messageKind(String? rawType) {
    if (rawType == 'NoticeBoard') return MessageKind.noticeBoard;
    final type = (rawType ?? '').toLowerCase();
    if (type.contains('hiany') || type.contains('hiány')) {
      return MessageKind.missingItem;
    }
    return MessageKind.note;
  }

  static OmissionState omissionState(String raw) => switch (raw) {
    'Igazolt' => OmissionState.excused,
    'Igazolatlan' => OmissionState.unexcused,
    'Igazolando' => OmissionState.pending,
    _ => OmissionState.unknown,
  };

  static EntityRef _ref(UidObj obj, [String name = '']) =>
      EntityRef(obj.uid, id: obj.id, name: name);

  static EntityRef _subject(Subject s) => _ref(s, s.name);

  static EntityRef _uidRef(String uid) =>
      EntityRef(uid, id: UidObj(uid: uid).id);

  static StudentRecord student(Student s) =>
      StudentRecord(uid: s.uid, id: s.id, name: s.name, birthday: s.birthdate);

  static ClassGroupRecord classGroup(ClassGroup c) => ClassGroupRecord(
    uid: c.uid,
    id: c.id,
    name: c.name,
    isActive: c.isActive,
    isClass: isClassGroup(c.type),
    rawType: c.type,
    educationalOrderUid: c.studyTask!.uid,
    educationalOrderName: c.studyTask!.name,
    educationalOrderDescription: c.studyTask!.description,
  );

  static GradeRecord grade(Grade g) => GradeRecord(
    uid: g.uid,
    id: g.id,
    recordedAt: g.recordDate,
    createdAt: g.creationDate,
    subject: _subject(g.subject),
    classGroup: _ref(g.classGroup),
    topic: g.topic,
    typeLabel: g.type.description,
    modeLabel: g.mode?.description,
    valueKind: gradeValueKind(g.valueType.name),
    valueLabel: g.valueType.name,
    numericValue: g.numericValue,
    textValue: g.strValue,
    weightPercentage: g.weightPercentage,
    teacher: g.teacher,
    period: gradePeriod(g.type.name),
  );

  static LessonRecord lesson(Lesson l) {
    final kind = lessonKind(l.type.name);
    return LessonRecord(
      uid: l.uid,
      id: l.id,
      start: l.start,
      end: l.end,
      dailyNth: l.lessonNumber,
      yearlyNth: l.lessonSeqNumber,
      name: kind == LessonKind.event ? simplifyEventName(l.name) : l.name,
      topic: l.theme,
      roomName: l.roomName,
      kind: kind,
      cancelled: lessonCancelled(l.state.name),
      rawState: l.state.name,
      rawType: l.type.name,
      teacher: l.teacher,
      substituteTeacher: l.substituteTeacher,
      modifiedAt: l.lastModifiedAt,
      classGroup: l.classGroup == null
          ? null
          : _ref(l.classGroup!, l.classGroup!.name),
      subject: l.subject == null ? null : _subject(l.subject!),
      test: l.assessmentUid == null ? null : _uidRef(l.assessmentUid!),
      homework: l.homeworkUid == null ? null : _uidRef(l.homeworkUid!),
    );
  }

  static HomeworkRecord homework(Homework h) => HomeworkRecord(
    uid: h.uid,
    id: h.id,
    teacherName: h.teacherName,
    dueDate: h.dueDate,
    startDate: h.startDate,
    description: h.description,
    createdAt: h.creationDate,
    subject: _subject(h.subject),
    classGroup: _ref(h.classGroup),
  );

  static TestRecord test(Test t) => TestRecord(
    uid: t.uid,
    id: t.id,
    topic: t.theme,
    methodLabel: t.method.description,
    teacherName: t.teacherName,
    createdAt: t.reportDate,
    classGroup: _ref(t.classGroup),
  );

  /// Null for an omission without a lesson, it can't be shown anywhere
  static OmissionRecord? omission(Omission o) {
    final lesson = o.lesson;
    if (lesson == null) return null;
    return OmissionRecord(
      uid: o.uid,
      id: o.id,
      lateMins: o.lateForMin,
      state: omissionState(o.state),
      teacherName: o.teacher,
      proofTypeLabel: o.proofType?.description,
      createdAt: o.createdAt,
      classGroup: o.classGroup == null ? null : _ref(o.classGroup!),
      lessonStart: lesson.start,
      lessonEnd: lesson.end,
    );
  }

  static MessageRecord noticeBoardItem(NoticeBoardItem m) => MessageRecord(
    uid: m.uid,
    id: m.id,
    author: m.author,
    title: m.title,
    contentHtml: m.contentHTML,
    contentText: m.contentText,
    createdAt: m.date,
    validFrom: m.validFrom,
    validTo: m.validTo,
    kind: MessageKind.noticeBoard,
    rawType: 'NoticeBoard',
  );

  static MessageRecord infoBoardItem(InfoBoardItem m) => MessageRecord(
    uid: m.uid,
    id: m.id,
    author: m.author,
    title: m.title,
    contentHtml: m.contentHTML,
    contentText: m.contentText,
    createdAt: m.date,
    itemCreatedAt: m.createdAt,
    kind: messageKind(m.type.name),
    rawType: m.type.name,
  );

  static SubjectRecord subject(DktSubject s) =>
      SubjectRecord(uid: s.uid, id: s.id, name: s.name);

  static ClassAverageRecord classAverage(ClassGroupSubjectAverage a) =>
      ClassAverageRecord(
        uid: a.uid,
        id: a.id,
        subject: _subject(a.subject),
        classAverage: a.classGroupAverage!,
        studentAverage: a.studentAverage!,
      );
}
