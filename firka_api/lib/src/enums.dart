// Isar stores these by name, so a value must never be renamed.

enum LessonKind {
  lesson,
  event,

  /// A slot in the timetable with no lesson in it
  free,
}

enum GradeValueKind { other, numeric, percentage }

enum GradePeriod { regular, halfYear, yearEnd }

enum MessageKind {
  note,
  noticeBoard,

  /// A teacher's note about missing homework or equipment
  missingItem,
}

enum OmissionState { excused, unexcused, pending, unknown }
