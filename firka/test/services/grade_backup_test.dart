import 'dart:convert';

import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/services/grade_backup_service.dart';
import 'package:firka_api/firka_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('autoSaveDue', () {
    bool due(DateTime? last, GradeBackupInterval interval, DateTime now) =>
        GradeBackupService.autoSaveDue(last, interval, now);

    test('saves right away the first time', () {
      expect(due(null, GradeBackupInterval.yearEnd, DateTime(2026, 3)), true);
    });

    test('monthly saves once a calendar month', () {
      const i = GradeBackupInterval.monthly;
      expect(due(DateTime(2026, 3, 2), i, DateTime(2026, 3, 30)), false);
      expect(due(DateTime(2026, 3, 30), i, DateTime(2026, 4, 1)), true);
    });

    test('semester saves after the first semester and after the year', () {
      const i = GradeBackupInterval.semester;
      expect(due(DateTime(2025, 12, 1), i, DateTime(2026, 1, 31)), false);
      expect(due(DateTime(2025, 12, 1), i, DateTime(2026, 2, 1)), true);
      expect(due(DateTime(2026, 2, 3), i, DateTime(2026, 6, 30)), false);
      expect(due(DateTime(2026, 2, 3), i, DateTime(2026, 7, 2)), true);
    });

    test('year end looks back across the new year', () {
      const i = GradeBackupInterval.yearEnd;
      expect(due(DateTime(2025, 7, 5), i, DateTime(2026, 3)), false);
      expect(due(DateTime(2025, 6, 20), i, DateTime(2026, 3)), true);
    });
  });

  group('parseExport', () {
    Map<String, dynamic> grade(String uid) => {
      'Uid': uid,
      'RogzitesDatuma': '2026-01-02T10:00:00Z',
      'KeszitesDatuma': '2026-01-02T10:00:00Z',
      'Tantargy': {
        'Uid': '10,INF',
        'Nev': 'Informatika',
        'Kategoria': {'Uid': '1', 'Nev': 'Kötelező', 'Leiras': 'Kötelező'},
        'SortIndex': 10,
      },
      'Tipus': {'Uid': '1', 'Nev': 'evkozi_jegy_ertekeles', 'Leiras': ''},
      'ErtekFajta': {'Uid': '1', 'Nev': 'Osztalyzat', 'Leiras': ''},
      'ErtekeloTanarNeve': 'Turing Alan',
      'Jelleg': 'Ertekeles',
      'SzamErtek': 5,
      'SzovegesErtek': 'Jeles',
      'SulySzazalekErteke': 100,
      'OsztalyCsoport': {'Uid': '10'},
      'SortIndex': 0,
    };

    test('reads version 1 files, which hold KRÉTA JSON', () {
      final text = jsonEncode({
        'format': 'firka-grades',
        'version': 1,
        'grades': [
          grade('1'),
          {'Uid': '2'},
        ],
      });
      final grades = GradeBackupService.parseExport(text);
      expect(grades.map((g) => g.uid), ['1']);
      expect(grades.single.id, 1);
      expect(grades.single.valueKind, GradeValueKind.numeric);
      expect(grades.single.subject.name, 'Informatika');
    });

    test('keeps the version 2 grades that parse', () {
      final record = GradeRecord(
        uid: '3',
        id: 3,
        recordedAt: DateTime(2026, 1, 2, 10),
        createdAt: DateTime(2026, 1, 2, 10),
        subject: EntityRef('10,INF', id: 10, name: 'Informatika'),
        classGroup: EntityRef('10', id: 10),
        typeLabel: 'Évközi jegy',
        valueKind: GradeValueKind.numeric,
        valueLabel: 'Osztalyzat',
        numericValue: 5,
        textValue: 'Jeles',
        weightPercentage: 100,
        teacher: 'Turing Alan',
        period: GradePeriod.yearEnd,
      );
      final text = jsonEncode({
        'format': 'firka-grades',
        'version': 2,
        'grades': [
          record.toJson(),
          {'uid': '4'},
        ],
      });
      final grades = GradeBackupService.parseExport(text);
      expect(grades.map((g) => g.uid), ['3']);
      expect(grades.single.period, GradePeriod.yearEnd);
    });

    test('rejects other JSON', () {
      expect(
        () => GradeBackupService.parseExport(jsonEncode({'grades': []})),
        throwsFormatException,
      );
      expect(
        () => GradeBackupService.parseExport(
          jsonEncode({'format': 'firka-grades', 'version': 3, 'grades': []}),
        ),
        throwsFormatException,
      );
    });
  });
}
