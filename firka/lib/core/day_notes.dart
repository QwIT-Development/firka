import 'dart:convert';

import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:flutter/foundation.dart';

/// Something the student wrote on a day of the timetable: a note, a test
/// KRÉTA does not know about yet, or homework due that day. Kept on the
/// device only.
class DayNote {
  final bool test;
  final bool homework;
  final String text;

  /// The lesson a test or homework is in, its subject and number that day
  final String? subject;
  final int? lessonNth;

  /// The subject's cacheKey for homework, which finds its lesson even after
  /// the subject is renamed
  final int? subjectKey;

  const DayNote.note(this.text)
    : test = false,
      homework = false,
      subject = null,
      lessonNth = null,
      subjectKey = null;

  const DayNote.test(
    this.text, {
    required this.subject,
    required this.lessonNth,
  }) : test = true,
       homework = false,
       subjectKey = null;

  const DayNote.homework(
    this.text, {
    required this.subject,
    required this.subjectKey,
    required this.lessonNth,
  }) : test = false,
       homework = true;

  factory DayNote.fromJson(Map<String, dynamic> json) => json['test'] == true
      ? DayNote.test(
          json['text'] as String,
          subject: json['subject'] as String?,
          lessonNth: json['nth'] as int?,
        )
      : json['homework'] == true
      ? DayNote.homework(
          json['text'] as String,
          subject: json['subject'] as String?,
          subjectKey: json['subjectKey'] as int?,
          lessonNth: json['nth'] as int?,
        )
      : DayNote.note(json['text'] as String);

  Map<String, dynamic> toJson() => {
    'text': text,
    if (test) ...{'test': true, 'subject': subject, 'nth': lessonNth},
    if (homework) ...{
      'homework': true,
      'subject': subject,
      'subjectKey': subjectKey,
      'nth': lessonNth,
    },
  };
}

String dayKey(DateTime day) =>
    '${day.year}-${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

Map<String, List<DayNote>> _read() {
  try {
    final decoded = jsonDecode(Settings.dayNotes.value) as Map<String, dynamic>;
    return {
      for (final e in decoded.entries)
        e.key: [
          for (final n in e.value as List)
            DayNote.fromJson(n as Map<String, dynamic>),
        ],
    };
  } catch (_) {
    return {};
  }
}

/// Every day's notes, so the timetable redraws the moment one is added.
late final dayNotes = ValueNotifier<Map<String, List<DayNote>>>(_read());

List<DayNote> notesOn(DateTime day) => dayNotes.value[dayKey(day)] ?? const [];

Future<void> _save(Map<String, List<DayNote>> notes) async {
  dayNotes.value = notes;
  await Settings.dayNotes.set(
    jsonEncode({
      for (final e in notes.entries)
        if (e.value.isNotEmpty) e.key: [for (final n in e.value) n.toJson()],
    }),
  );
}

Future<void> addDayNote(DateTime day, DayNote note) {
  final notes = {...dayNotes.value};
  notes[dayKey(day)] = [...notesOn(day), note];
  return _save(notes);
}

Future<void> removeDayNote(DateTime day, DayNote note) {
  final notes = {...dayNotes.value};
  notes[dayKey(day)] = [...notesOn(day)]..remove(note);
  return _save(notes);
}
