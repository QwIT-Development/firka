import 'dart:convert';

import 'package:firka_common/core/icon_helper.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';

/// What the user changed about one subject: its shown name, the teacher's
/// shown name, its icon, its rounding and which notifications it sends.
/// A null field means "as KRÉTA has it".
class SubjectOverride {
  String? name;
  String? teacher;
  ClassIcon? icon;
  double? rounding;

  /// Notification kind -> on. A kind missing from the map is on.
  final Map<String, bool> notify;

  SubjectOverride({
    this.name,
    this.teacher,
    this.icon,
    this.rounding,
    Map<String, bool>? notify,
  }) : notify = notify ?? {};

  bool get isEmpty =>
      name == null &&
      teacher == null &&
      icon == null &&
      rounding == null &&
      notify.values.every((on) => on);

  bool notifies(String kind) => notify[kind] ?? true;

  factory SubjectOverride.fromJson(Map<String, dynamic> json) {
    return SubjectOverride(
      name: json['name'] as String?,
      teacher: json['teacher'] as String?,
      icon: ClassIcon.values.asNameMap()[json['icon']],
      rounding: (json['rounding'] as num?)?.toDouble(),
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
    if (notify.isNotEmpty) 'notify': notify,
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
