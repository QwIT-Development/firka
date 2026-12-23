import 'dart:convert';
import 'dart:io';

import 'package:firka_plugin_core/src/wit/wit.dart';
import 'package:flutter_test/flutter_test.dart';

/// Types of the runtime that are not generated; their Dart is written by hand
const _handWritten = {
  'BackendCall',
  'BackendReply',
  'HookCall',
  'SchoolDataCall',
  'Records',
  'UiCall',
};

/// `fromJson` of every generated type; the typedefs are read by hand
final _fromJson = <String, Object? Function(Object?)>{
  'Align': Align.fromJson,
  'AppState': AppState.fromJson,
  'BackendError': BackendError.fromJson,
  'Button': Button.fromJson,
  'ButtonStyle': ButtonStyle.fromJson,
  'Canvas': Canvas.fromJson,
  'Card': Card.fromJson,
  'Chips': Chips.fromJson,
  'CircleOp': CircleOp.fromJson,
  'ClassAverageRecord': ClassAverageRecord.fromJson,
  'ClassGroupRecord': ClassGroupRecord.fromJson,
  'Color': Color.fromJson,
  'ColorToken': ColorToken.fromJson,
  'Condition': Condition.fromJson,
  'Edge': Edge.fromJson,
  'EntityRef': EntityRef.fromJson,
  'EventData': EventData.fromJson,
  'Flex': Flex.fromJson,
  'Grade': Grade.fromJson,
  'GradePeriod': GradePeriod.fromJson,
  'GradeRecord': GradeRecord.fromJson,
  'GradeValueKind': GradeValueKind.fromJson,
  'HomeCard': HomeCard.fromJson,
  'HomeworkRecord': HomeworkRecord.fromJson,
  'HostError': HostError.fromJson,
  'Icon': Icon.fromJson,
  'IconButton': IconButton.fromJson,
  'Image': Image.fromJson,
  'InitContext': InitContext.fromJson,
  'LabelOp': LabelOp.fromJson,
  'LegacyRecords': LegacyRecords.fromJson,
  'Level': Level.fromJson,
  'LessonKind': LessonKind.fromJson,
  'LessonRecord': LessonRecord.fromJson,
  'LineOp': LineOp.fromJson,
  'ListView': ListView.fromJson,
  'MessageKind': MessageKind.fromJson,
  'MessageRecord': MessageRecord.fromJson,
  'Node': Node.fromJson,
  'NodeKind': NodeKind.fromJson,
  'Notification': Notification.fromJson,
  'OmissionRecord': OmissionRecord.fromJson,
  'OmissionState': OmissionState.fromJson,
  'Op': Op.fromJson,
  'Query': Query.fromJson,
  'RectOp': RectOp.fromJson,
  'RecordKind': RecordKind.fromJson,
  'Request': Request.fromJson,
  'Response': Response.fromJson,
  'Session': Session.fromJson,
  'Slider': Slider.fromJson,
  'StudentRecord': StudentRecord.fromJson,
  'SubjectRecord': SubjectRecord.fromJson,
  'Table': Table.fromJson,
  'TestRecord': TestRecord.fromJson,
  'Text': Text.fromJson,
  'TextField': TextField.fromJson,
  'TextStyle': TextStyle.fromJson,
  'TintedIcon': TintedIcon.fromJson,
  'TimeRange': TimeRange.fromJson,
  'Toggle': Toggle.fromJson,
  'UiEvent': UiEvent.fromJson,
  'UiTree': UiTree.fromJson,
  'Value': Value.fromJson,
  'Account': Account.fromJson,
  'Timestamp': (json) => json as int,
  'NodeId': (json) => json as int,
  'Row': (json) => [
    for (final entry in json as List<Object?>)
      ((entry as List<Object?>)[0] as String, Value.fromJson(entry[1])),
  ],
};

/// `toJson` of the typedefs
final _toJson = <String, Object? Function(Object? value)>{
  'Timestamp': (value) => value as int,
  'NodeId': (value) => value as int,
  'Row': (value) => [
    for (final (key, v) in value as List<(String, Value)>) [key, v.toJson()],
  ],
};

/// Replaces Dart records by the lists they are in JSON, so `equals` can compare them
Object? _plain(Object? value) => switch (value) {
  Map<Object?, Object?>() => {
    for (final MapEntry(:key, :value) in value.entries) key: _plain(value),
  },
  List<Object?>() => [for (final e in value) _plain(e)],
  (Object? a, Object? b) => [_plain(a), _plain(b)],
  (Object? a, Object? b, Object? c) => [_plain(a), _plain(b), _plain(c)],
  _ => value,
};

/// `toJson` of every generated type and typedef
Object? _encode(String name, Object? value) {
  final toJson = _toJson[name];
  return toJson != null ? toJson(value) : _plain((value as dynamic).toJson());
}

void main() {
  final fixture = jsonDecode(
    File('test/fixtures/wit.json').readAsStringSync(),
  ) as Map<String, Object?>;

  test('every WIT type round-trips through its JSON', () {
    final names = fixture.keys.map((key) => key.split('#').first).toSet();
    final covered = _fromJson.keys.toSet()..addAll(_handWritten);
    expect(
      names.difference(covered),
      isEmpty,
      reason: 'types without a parser',
    );
    expect(
      covered.difference(names),
      isEmpty,
      reason: 'parsers without a sample',
    );

    for (final entry in fixture.entries) {
      final name = entry.key.split('#').first;
      if (_handWritten.contains(name)) continue;
      final Object? json = entry.value;
      final value = _fromJson[name]!(json);
      expect(_encode(name, value), equals(json), reason: entry.key);
    }
  });
}
