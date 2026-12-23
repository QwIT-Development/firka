import 'package:firka/plugins/ui/plugin_view.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

wit.UiTree _tree(List<wit.NodeKind> kinds, {int root = 0}) => wit.UiTree(
  nodes: [for (final k in kinds) wit.Node(key: null, kind: k)],
  root: root,
);

void main() {
  testWidgets('tapping a button sends its handler', (tester) async {
    final events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PluginTreeView(
            tree: _tree([
              wit.NodeKindColumn(
                wit.Flex(
                  children: [1, 2],
                  main: wit.Align.start,
                  cross: wit.Align.start,
                  gap: 8,
                ),
              ),
              const wit.NodeKindText(
                wit.Text(value: 'Hello', style: wit.TextStyle.b16r),
              ),
              const wit.NodeKindButton(
                wit.Button(
                  label: 'Go',
                  onTap: 'go',
                  style: wit.ButtonStyle.primary,
                ),
              ),
            ]),
            onEvent: (handler, _) => events.add(handler),
          ),
        ),
      ),
    );
    expect(find.text('Hello'), findsOneWidget);
    await tester.tap(find.text('Go'));
    expect(events, ['go']);
  });

  testWidgets('a toggle reports its new value', (tester) async {
    wit.EventData? got;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PluginTreeView(
            tree: _tree([
              const wit.NodeKindToggle(
                wit.Toggle(value: false, onChange: 'dark'),
              ),
            ]),
            onEvent: (_, data) => got = data,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(Switch));
    expect(got, isA<wit.EventDataToggled>().having((e) => e.value, 'on', true));
  });

  testWidgets('a child index outside the arena renders nothing', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PluginTreeView(
            tree: _tree([
              wit.NodeKindColumn(
                wit.Flex(
                  children: [1, 99, -1],
                  main: wit.Align.start,
                  cross: wit.Align.start,
                  gap: 4,
                ),
              ),
              const wit.NodeKindHeading('ok'),
            ]),
            onEvent: (_, _) {},
          ),
        ),
      ),
    );
    expect(find.text('ok'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a cycle stops at the node it loops back to', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PluginTreeView(
            tree: _tree([
              wit.NodeKindPadding(
                wit.Padding(
                  insets: wit.Edge(left: 1, top: 1, right: 1, bottom: 1),
                  child: 0,
                ),
              ),
            ]),
            onEvent: (_, _) {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
