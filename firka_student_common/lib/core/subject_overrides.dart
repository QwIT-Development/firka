import 'dart:convert';

import 'package:firka_student_common/core/icon_helper.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:kreta_student/data/models/subject_cache_model.dart';

/// What the user changed about one subject: its shown name, the teacher's
/// shown name, its icon, its rounding and which notifications it sends.
/// A null field means "as KRÉTA has it".
class SubjectOverride {
  String? name;
  String? teacher;
  ClassIcon? icon;
  double? rounding;
  SubjectExcusal? excusal;

  /// Notification kind -> on. A kind missing from the map is on.
  final Map<String, bool> notify;

  SubjectOverride({
    this.name,
    this.teacher,
    this.icon,
    this.rounding,
    this.excusal,
    Map<String, bool>? notify,
  }) : notify = notify ?? {};

  bool get isEmpty =>
      name == null &&
      teacher == null &&
      icon == null &&
      rounding == null &&
      excusal == null &&
      notify.values.every((on) => on);

  bool notifies(String kind) => notify[kind] ?? true;

  factory SubjectOverride.fromJson(Map<String, dynamic> json) {
    return SubjectOverride(
      name: json['name'] as String?,
      teacher: json['teacher'] as String?,
      icon: ClassIcon.values.asNameMap()[json['icon']],
      rounding: (json['rounding'] as num?)?.toDouble(),
      excusal: json['excusal'] == null
          ? null
          : SubjectExcusal.fromJson(json['excusal'] as Map<String, dynamic>),
      notify: (json['notify'] as Map<String, dynamic>?)?.map(
        (k, v) => MapEntry(k, v as bool),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    if (name != null) 'name': name,
    if (teacher != null) 'teacher': teacher,
    if (icon != null) 'icon': icon!.name,
    if (rounding != null) 'rounding': rounding,
    if (excusal != null) 'excusal': excusal!.toJson(),
    if (notify.isNotEmpty) 'notify': notify,
  };
}

enum ExcusalKind { week, abWeek, subject }

/// The lessons of a subject the student does not have to attend
/// ("felmentés"). They show as dismissed in the timetable.
class SubjectExcusal {
  final ExcusalKind kind;

  /// The excused weekly lessons as [slot] keys, unused for
  /// [ExcusalKind.subject]
  final Set<String> slots;

  const SubjectExcusal(this.kind, [this.slots = const {}]);

  /// A lesson's place in the week, "1-8:00" for Monday 8:00. [aWeek] adds
  /// "A-" or "B-" for lessons that only happen every other week.
  static String slot(DateTime start, [bool? aWeek]) {
    final week = aWeek == null ? '' : (aWeek ? 'A-' : 'B-');
    final minute = start.minute.toString().padLeft(2, '0');
    return '$week${start.weekday}-${start.hour}:$minute';
  }

  /// Whether the lesson starting at [start] is one of the excused ones
  bool covers(DateTime start) => switch (kind) {
    ExcusalKind.subject => true,
    ExcusalKind.week => slots.contains(slot(start)),
    ExcusalKind.abWeek => slots.contains(slot(start, start.isAWeek())),
  };

  /// Null for a kind this version does not know, so the subject's other
  /// overrides still load
  static SubjectExcusal? fromJson(Map<String, dynamic> json) {
    final kind = ExcusalKind.values.asNameMap()[json['kind']];
    if (kind == null) return null;
    return SubjectExcusal(kind, {...?(json['slots'] as List?)?.cast<String>()});
  }

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    if (slots.isNotEmpty) 'slots': slots.toList(),
  };
}

/// Notification kinds a subject can switch off on its own.
abstract final class SubjectNotify {
  static const grades = 'grades';
  static const homeworkTests = 'homeworkTests';
  static const absences = 'absences';
  static const lessons = 'lessons';
}

/// Loaded from the app's settings at start and after every change, so the
/// shared widgets can read it without knowing about the settings.
final subjectOverrides = <int, SubjectOverride>{};

void loadSubjectOverrides(String json) {
  subjectOverrides.clear();
  try {
    final decoded = jsonDecode(json) as Map<String, dynamic>;
    for (final entry in decoded.entries) {
      final key = int.tryParse(entry.key);
      if (key == null) continue;
      subjectOverrides[key] = SubjectOverride.fromJson(
        entry.value as Map<String, dynamic>,
      );
    }
  } catch (_) {}
}

String encodeSubjectOverrides() => jsonEncode({
  for (final entry in subjectOverrides.entries)
    if (!entry.value.isEmpty) '${entry.key}': entry.value.toJson(),
});

extension SubjectOverrideExtension on SubjectCacheModel {
  SubjectOverride? get override => subjectOverrides[cacheKey];

  /// The name to show, the user's rename if there is one
  String get displayName => override?.name ?? name;

  /// [teacher] as shown for this subject, the user's rename if there is one
  String displayTeacher(String teacher) => override?.teacher ?? teacher;

  ClassIcon? get displayIcon => override?.icon ?? getIconType(this);
}
