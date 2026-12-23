import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka_api/firka_api.dart';
import 'package:firka_common/data/isar_writes.dart';
import 'package:firka_common/data/models/class_group_cache_model.dart';
import 'package:firka_common/data/models/grade_cache_model.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/models/message_cache_model.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:isar_community/isar.dart';
import 'package:logging/logging.dart';

/// Background isolates can start after an update before the app is opened,
/// so they run it too. Running it twice is harmless.
Future<void> migrateBackendNeutralCacheOnce(Isar isar) async {
  await fillTokenPlatforms(isar);
  if (Settings.backendNeutralMigrationDone.value) return;
  await migrateBackendNeutralCache(isar);
  await Settings.backendNeutralMigrationDone.set(true);
  Logger(
    'Init',
  ).info('One-time migration: filled backend-neutral cache fields');
}

/// KRÉTA was built in before plugins: its accounts have no platform and
/// were cached with the old salt. Runs on every start because it has no own
/// setting, but reads a few rows and writes only while such rows are left.
Future<void> fillTokenPlatforms(Isar isar) {
  return isarWrite(
    () => isar.writeTxn(() async {
      final tokens = await isar.tokenModels.where().findAll();
      final old = [
        for (final t in tokens)
          if (t.platform == null ||
              t.backendId == 'kreta' && !t.legacyCacheSalt)
            t
              // the only platform a row this old can be on
              ..platform ??= 'kreta_student'
              ..legacyCacheSalt = t.backendId == 'kreta',
      ];
      if (old.isNotEmpty) await isar.tokenModels.putAll(old);
    }),
  );
}

/// Fills the backend-neutral fields of rows cached before backends were
/// pluggable. All of those rows are KRÉTA's, so its raw labels are read the
/// way the KRÉTA plugin reads them.
Future<void> migrateBackendNeutralCache(Isar isar) {
  return isarWrite(
    () => isar.writeTxn(() async {
      final tokens = await isar.tokenModels.where().findAll();
      for (final token in tokens) {
        if (token.backendId.isEmpty) token.backendId = 'kreta';
      }
      await isar.tokenModels.putAll(tokens);

      final lessons = await isar.lessonCacheModels.where().findAll();
      for (final lesson in lessons) {
        lesson
          ..kind = _lessonKind(lesson.type)
          ..cancelled = _lessonCancelled(lesson.state);
        if (lesson.kind == LessonKind.event) {
          lesson.name = _simplifyEventName(lesson.name);
        }
      }
      await isar.lessonCacheModels.putAll(lessons);

      final grades = await isar.gradeCacheModels.where().findAll();
      for (final grade in grades) {
        grade.valueKind = _gradeValueKind(grade.valueType);
      }
      await isar.gradeCacheModels.putAll(grades);

      final groups = await isar.classGroupCacheModels.where().findAll();
      for (final group in groups) {
        group.isClass = _isClassGroup(group.type);
      }
      await isar.classGroupCacheModels.putAll(groups);

      final messages = await isar.messageCacheModels.where().findAll();
      for (final message in messages) {
        message.kind = _messageKind(message.type);
      }
      await isar.messageCacheModels.putAll(messages);
    }),
  );
}

LessonKind _lessonKind(String typeName) => switch (typeName) {
  'TanevRendjeEsemeny' => LessonKind.event,
  'UresOra' => LessonKind.free,
  _ => LessonKind.lesson,
};

/// KRÉTA has no cancelled flag, a lesson that won't happen has a state with
/// "elmarad" in it
bool _lessonCancelled(String stateName) =>
    stateName.toLowerCase().contains('elmarad');

/// Drops the day KRÉTA appends to an event's name
String _simplifyEventName(String name) => name.replaceAll(
  RegExp(
    r' \((Nem órarendi nap|Hétfő|Kedd|Szerda|Csütörtök|Péntek|Szombat|Vasárnap)\)',
  ),
  '',
);

GradeValueKind _gradeValueKind(String valueTypeName) => switch (valueTypeName) {
  'Osztalyzat' => GradeValueKind.numeric,
  'Szazalekos' => GradeValueKind.percentage,
  _ => GradeValueKind.other,
};

bool _isClassGroup(String type) => type == 'Osztaly';

MessageKind _messageKind(String? rawType) {
  if (rawType == 'NoticeBoard') return MessageKind.noticeBoard;
  final type = (rawType ?? '').toLowerCase();
  if (type.contains('hiany') || type.contains('hiány')) {
    return MessageKind.missingItem;
  }
  return MessageKind.note;
}
