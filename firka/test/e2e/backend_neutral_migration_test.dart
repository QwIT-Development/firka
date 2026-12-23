import 'dart:io';

import 'package:firka/app/backend_neutral_migration.dart';
import 'package:firka_api/firka_api.dart';
import 'package:firka_common/data/database.dart';
import 'package:firka_common/data/models/class_group_cache_model.dart';
import 'package:firka_common/data/models/grade_cache_model.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/models/message_cache_model.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall methodCall) async => Directory.systemTemp.path,
        );
  });

  test(
    'rows cached before backends existed get their neutral fields',
    () async {
      final isar = await initDB();
      await isar.writeTxn(() => isar.clear());

      final now = DateTime(2026, 3, 4, 8);
      LessonCacheModel lesson(
        int key,
        String name,
        String type,
        String state,
      ) => LessonCacheModel()
        ..cacheKey = key
        ..createdAt = now
        ..start = now
        ..end = now.add(const Duration(minutes: 45))
        ..name = name
        ..type = type
        ..state = state;

      await isar.writeTxn(() async {
        await isar.tokenModels.put(
          TokenModel()
            ..key = 1
            ..studentId = 1
            ..username = 'student'
            ..iss = 'firka-test'
            ..idToken = ''
            ..accessToken = 'a'
            ..refreshToken = 'r'
            ..expiryDate = now
            ..backendId = '',
        );
        await isar.lessonCacheModels.putAll([
          lesson(1, 'Matematika', 'UresOra', 'Naplozott'),
          lesson(2, 'Fizika', 'TanitasiOra', 'Elmaradt'),
          lesson(3, 'X (Kedd)', 'TanevRendjeEsemeny', 'Naplozott'),
          lesson(4, 'Kémia', 'TanitasiOra', 'Naplozott'),
        ]);
        await isar.gradeCacheModels.put(
          GradeCacheModel()
            ..cacheKey = 1
            ..createdAt = now
            ..type = 'Évközi jegy'
            ..valueType = 'Szazalekos'
            ..writtenAt = now
            ..textValue = '87%'
            ..teacherName = 'Tanár',
        );
        await isar.classGroupCacheModels.put(
          ClassGroupCacheModel()
            ..cacheKey = 1
            ..createdAt = now
            ..name = '9.A'
            ..isActive = true
            ..type = 'Osztaly'
            ..educationalOrderUid = '1'
            ..educationalOrderName = ''
            ..educationalOrderDescription = '',
        );
        await isar.messageCacheModels.put(
          MessageCacheModel()
            ..cacheKey = 1
            ..createdAt = now
            ..author = 'Tanár'
            ..title = 'Felszerelés'
            ..contentHtml = ''
            ..type = 'HianyzoFelszereles',
        );
      });

      await migrateBackendNeutralCache(isar);

      expect((await isar.tokenModels.get(1))!.backendId, 'kreta');

      final free = (await isar.lessonCacheModels.get(1))!;
      expect(free.kind, LessonKind.free);
      expect(free.isCancelled, isTrue);

      final cancelled = (await isar.lessonCacheModels.get(2))!;
      expect(cancelled.kind, LessonKind.lesson);
      expect(cancelled.cancelled, isTrue);

      final event = (await isar.lessonCacheModels.get(3))!;
      expect(event.kind, LessonKind.event);
      expect(event.name, 'X');

      final held = (await isar.lessonCacheModels.get(4))!;
      expect(held.kind, LessonKind.lesson);
      expect(held.isCancelled, isFalse);

      expect(
        (await isar.gradeCacheModels.get(1))!.valueKind,
        GradeValueKind.percentage,
      );
      expect((await isar.classGroupCacheModels.get(1))!.isClass, isTrue);
      expect(
        (await isar.messageCacheModels.get(1))!.kind,
        MessageKind.missingItem,
      );

      final events = await isar.lessonCacheModels.filter().events().findAll();
      expect(events.map((l) => l.cacheKey), [3]);
    },
  );
}
