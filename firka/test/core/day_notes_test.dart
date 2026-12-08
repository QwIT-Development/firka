import 'package:firka/core/day_notes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('homework keeps its subject and lesson through json', () {
    const hw = DayNote.homework(
      'Feladatlap 1-5',
      subject: 'Matematika',
      subjectKey: 42,
      lessonNth: 3,
    );

    final back = DayNote.fromJson(hw.toJson());

    expect(back.homework, isTrue);
    expect(back.test, isFalse);
    expect(back.text, 'Feladatlap 1-5');
    expect(back.subjectKey, 42);
    expect(back.lessonNth, 3);
  });

  test('notes saved before homework existed still load as notes', () {
    final note = DayNote.fromJson({'text': 'Tornacucc'});

    expect(note.homework, isFalse);
    expect(note.test, isFalse);
    expect(note.subjectKey, isNull);
  });
}
