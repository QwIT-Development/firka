import 'package:firka_api/firka_api.dart';
import 'package:kreta_api/kreta_api.dart';
import 'package:test/test.dart';

Map<String, dynamic> _subject() => {
  'Uid': '77',
  'Nev': 'Matematika',
  'Kategoria': {'Uid': '1', 'Nev': 'matematika', 'Leiras': 'Matematika'},
  'SortIndex': 0,
};

Map<String, dynamic> _lesson({
  String type = 'TanitasiOra',
  String state = 'Naplozott',
  String name = 'Matematika',
}) => {
  'Uid': '1234,TanitasiOra,2026-03-04T07:00:00Z',
  'Datum': '2026-03-04T00:00:00Z',
  'KezdetIdopont': '2026-03-04T07:00:00Z',
  'VegIdopont': '2026-03-04T07:45:00Z',
  'Nev': name,
  'Oraszam': 1,
  'OraEvesSorszama': 100,
  'OsztalyCsoport': {'Uid': '9', 'Nev': '9.A'},
  'TanarNeve': 'Teszt Tanár',
  'Tantargy': _subject(),
  'Tema': null,
  'TeremNeve': '101',
  'Tipus': {'Uid': '1', 'Nev': type, 'Leiras': type},
  'Allapot': {'Uid': '1', 'Nev': state, 'Leiras': state},
  'HelyettesTanarNeve': null,
  'HaziFeladatUid': null,
  'BejelentettSzamonkeresUid': '555',
  'IsTanuloHaziFeladatEnabled': false,
  'IsHaziFeladatMegoldva': false,
  'Csatolmanyok': [],
  'IsDigitalisOra': false,
  'Letrehozas': '2026-01-01T00:00:00Z',
  'UtolsoModositas': '2026-01-02T00:00:00Z',
};

void main() {
  group('string helpers', () {
    test('lesson kind', () {
      expect(KretaMapper.lessonKind('TanevRendjeEsemeny'), LessonKind.event);
      expect(KretaMapper.lessonKind('UresOra'), LessonKind.free);
      expect(KretaMapper.lessonKind('TanitasiOra'), LessonKind.lesson);
    });

    test('cancelled lessons', () {
      expect(KretaMapper.lessonCancelled('Elmaradt'), isTrue);
      expect(KretaMapper.lessonCancelled('Naplozott'), isFalse);
    });

    test('event names lose the day', () {
      expect(
        KretaMapper.simplifyEventName('Őszi szünet (Hétfő)'),
        'Őszi szünet',
      );
      expect(
        KretaMapper.simplifyEventName(
          'Tanítás nélküli munkanap (Nem órarendi nap)',
        ),
        'Tanítás nélküli munkanap',
      );
    });

    test('grade value kind', () {
      expect(KretaMapper.gradeValueKind('Osztalyzat'), GradeValueKind.numeric);
      expect(
        KretaMapper.gradeValueKind('Szazalekos'),
        GradeValueKind.percentage,
      );
      expect(KretaMapper.gradeValueKind('Szoveges'), GradeValueKind.other);
    });

    test('grade period', () {
      expect(
        KretaMapper.gradePeriod('evvegi_jegy_ertekeles'),
        GradePeriod.yearEnd,
      );
      expect(
        KretaMapper.gradePeriod('felevi_jegy_ertekeles'),
        GradePeriod.halfYear,
      );
      expect(
        KretaMapper.gradePeriod('evkozi_jegy_ertekeles'),
        GradePeriod.regular,
      );
    });

    test('message kind', () {
      expect(KretaMapper.messageKind('NoticeBoard'), MessageKind.noticeBoard);
      expect(
        KretaMapper.messageKind('HianyzoFelszereles'),
        MessageKind.missingItem,
      );
      expect(KretaMapper.messageKind('Egyeb'), MessageKind.note);
      expect(KretaMapper.messageKind(null), MessageKind.note);
    });

    test('omission state', () {
      expect(KretaMapper.omissionState('Igazolt'), OmissionState.excused);
      expect(KretaMapper.omissionState('Igazolatlan'), OmissionState.unexcused);
      expect(KretaMapper.omissionState('Igazolando'), OmissionState.pending);
      expect(KretaMapper.omissionState('???'), OmissionState.unknown);
    });
  });

  test('a lesson keeps the id it was cached under', () {
    final dto = Lesson.fromJson(_lesson());
    final record = KretaMapper.lesson(dto);

    expect(record.id, dto.uid.hashCode);
    expect(record.uid, dto.uid);
    expect(record.kind, LessonKind.lesson);
    expect(record.subject!.id, 77);
    expect(record.classGroup!.name, '9.A');
    expect(record.test!.id, 555);
    expect(record.homework, isNull);
  });

  test('a free slot in a cancelled state', () {
    final record = KretaMapper.lesson(
      Lesson.fromJson(_lesson(type: 'UresOra', state: 'Elmaradt')),
    );
    expect(record.kind, LessonKind.free);
    expect(record.cancelled, isTrue);
    expect(record.rawType, 'UresOra');
    expect(record.rawState, 'Elmaradt');
  });

  test('event names are simplified', () {
    final record = KretaMapper.lesson(
      Lesson.fromJson(
        _lesson(type: 'TanevRendjeEsemeny', name: 'Téli szünet (Kedd)'),
      ),
    );
    expect(record.kind, LessonKind.event);
    expect(record.name, 'Téli szünet');
  });

  test('an omission without a lesson is dropped', () {
    final dto = Omission.fromJson({
      'Uid': '42',
      'Tantargy': _subject(),
      'Ora': null,
      'Datum': '2026-03-04T00:00:00Z',
      'RogzitoTanarNeve': 'Teszt Tanár',
      'Tipus': null,
      'Mod': null,
      'KesesPercben': null,
      'KeszitesDatuma': '2026-03-04T08:00:00Z',
      'IgazolasAllapota': 'Igazolt',
      'IgazolasTipusa': null,
      'OsztalyCsoport': {'Uid': '9'},
    });
    expect(KretaMapper.omission(dto), isNull);
  });
}
