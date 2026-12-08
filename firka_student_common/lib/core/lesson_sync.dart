import 'package:firka_student_common/core/icon_helper.dart';
import 'package:firka_student_common/core/subject_overrides.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:kreta_student/data/models/test_cache_model.dart';

extension LessonExcusalExtension on LessonCacheModel {
  /// The student set this lesson as excused in its subject's settings
  bool get isExcused =>
      excused || (attachedSubject?.override?.excusal?.covers(start) ?? false);
}

extension LessonSyncExtension on LessonCacheModel {
  /// The icon the phone sent along with the lesson
  ClassIcon? get syncedIcon => ClassIcon.values.asNameMap()[iconName];

  /// Plain JSON for cross-process sync, e.g. Wear OS. The test link is
  /// flattened to its topic and method, and the student's renames, icon and
  /// excusal of the subject are applied, as the watch has no overrides.
  Map<String, dynamic> toJson() {
    final shown = attachedSubject;
    return {
      'uid': uid,
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
      'dailyNth': dailyNth,
      'yearlyNth': yearlyNth,
      'name': shown?.override?.name ?? name,
      'topic': topic,
      'roomName': roomName,
      'state': state,
      'type': type,
      'teacher': teacher == null
          ? null
          : shown?.displayTeacher(teacher!) ?? teacher,
      'substituteTeacher': substituteTeacher,
      'test': test.value == null
          ? null
          : {'topic': test.value!.topic, 'method': test.value!.method},
      'icon': (shown?.displayIcon ?? syncedIcon)?.name,
      'excused': isExcused,
    };
  }
}

LessonCacheModel lessonFromJson(Map<String, dynamic> json) {
  final lesson = LessonCacheModel()
    ..uid = json['uid'] as String?
    ..start = DateTime.parse(json['start'] as String)
    ..end = DateTime.parse(json['end'] as String)
    ..dailyNth = json['dailyNth'] as int?
    ..yearlyNth = json['yearlyNth'] as int?
    ..name = json['name'] as String
    ..topic = json['topic'] as String?
    ..roomName = json['roomName'] as String?
    ..state = json['state'] as String
    ..type = json['type'] as String
    ..teacher = json['teacher'] as String?
    ..substituteTeacher = json['substituteTeacher'] as String?
    ..excused = json['excused'] as bool? ?? false
    ..iconName = json['icon'] as String?;
  final test = json['test'] as Map?;
  if (test != null) {
    lesson.test.value = TestCacheModel()
      ..topic = test['topic'] as String?
      ..method = test['method'] as String;
  }
  return lesson;
}
