import 'package:firka/l10n/app_localizations.dart';
import 'package:firka/plugins/settings/install_sheet.dart';
import 'package:firka/ui/phone/screens/settings/settings_toggle.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final info = PluginInfo(
    id: 'app.example.notes',
    name: 'Notes',
    description: 'Keeps notes.',
    version: '1.2.0',
    api: '1.0',
    category: 'feature',
    dir: '/tmp/notes',
    required_: ['ui.screen'],
    optional: ['net.http', 'ui.home-card'],
    sensitive: ['net.http'],
    settings: [],
    screens: [],
    backend: null,
    platforms: [],
  );

  /// Opens the app and the sheet; [result] holds null until the sheet closes
  Future<List<Set<String>?>> openSheet(WidgetTester tester) async {
    // a phone screen; on the test default of 600 px the buttons scroll away
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final result = <Set<String>?>[null];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showInstallSheet(context, info).then((r) => result[0] = r),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('lists every permission and returns them untouched', (
    tester,
  ) async {
    final result = await openSheet(tester);

    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Keeps notes.'), findsOneWidget);
    expect(find.text('Add screens'), findsOneWidget);
    expect(find.text('Card on the home screen'), findsOneWidget);
    expect(find.text('Internet access'), findsOneWidget);
    expect(find.byType(SettingsToggle), findsOneWidget);

    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();

    // required: ui.screen, non-sensitive: ui.home-card
    expect(result.single, {'ui.home-card'});
  });

  testWidgets('a switched-on sensitive permission is returned', (tester) async {
    final result = await openSheet(tester);

    await tester.tap(find.byType(SettingsToggle));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();

    expect(result.single, {'net.http', 'ui.home-card'});
  });

  testWidgets('cancelling returns null', (tester) async {
    final result = await openSheet(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(result.single, isNull);
  });
}
