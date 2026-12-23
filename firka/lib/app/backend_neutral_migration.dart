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
import 'package:kreta_api/kreta_api.dart';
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

/// Tokens saved before platforms existed are all on KRÉTA's platform. Runs
/// on every start because it has no own setting, but reads a few rows and
/// writes only while such rows are left.
Future<void> fillTokenPlatforms(Isar isar) {
  return isarWrite(
    () => isar.writeTxn(() async {
      final tokens = await isar.tokenModels
          .where()
          .filter()
          .platformIsNull()
          .findAll();
      if (tokens.isEmpty) return;
      for (final token in tokens) {
        // the only platform a row this old can be on
        token.platform = 'kreta_student';
      }
      await isar.tokenModels.putAll(tokens);
    }),
  );
}

/// Fills the backend-neutral fields of rows cached before backends were
/// pluggable. All of those rows are KRÉTA's, so its raw labels are read the
/// way [KretaMapper] reads them.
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
          ..kind = KretaMapper.lessonKind(lesson.type)
          ..cancelled = KretaMapper.lessonCancelled(lesson.state);
        if (lesson.kind == LessonKind.event) {
          lesson.name = KretaMapper.simplifyEventName(lesson.name);
        }
      }
      await isar.lessonCacheModels.putAll(lessons);

      final grades = await isar.gradeCacheModels.where().findAll();
      for (final grade in grades) {
        grade.valueKind = KretaMapper.gradeValueKind(grade.valueType);
      }
      await isar.gradeCacheModels.putAll(grades);

      final groups = await isar.classGroupCacheModels.where().findAll();
      for (final group in groups) {
        group.isClass = KretaMapper.isClassGroup(group.type);
      }
      await isar.classGroupCacheModels.putAll(groups);

      final messages = await isar.messageCacheModels.where().findAll();
      for (final message in messages) {
        message.kind = KretaMapper.messageKind(message.type);
      }
      await isar.messageCacheModels.putAll(messages);
    }),
  );
}
