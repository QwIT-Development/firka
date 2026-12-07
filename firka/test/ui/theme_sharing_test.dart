import 'package:firka/ui/phone/screens/themes/builtin_theme_id.dart';
import 'package:firka/ui/phone/screens/themes/user_theme.dart';
import 'package:firka/ui/phone/screens/themes/widgets/theme_qr_card.dart';
import 'package:firka_common/ui/theme/core_theme.dart';
import 'package:firka_common/ui/theme/grade_theme.dart';
import 'package:firka_common/ui/theme/theme_binary_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _testGradeColors = [
  resolveGrade(defaultGradeThemeId).light.grade1,
  resolveGrade(defaultGradeThemeId).light.grade2,
  resolveGrade(defaultGradeThemeId).light.grade3,
  resolveGrade(defaultGradeThemeId).light.grade4,
  resolveGrade(defaultGradeThemeId).light.grade5,
];

void main() {
  group('theme sharing binary format in firka', () {
    test('encode and decode url-safe base64 string for firkacore', () {
      final bytes = ThemeBinaryFormat.encodeCoreTheme(
        firkaCore,
        gradeColors: _testGradeColors,
      );
      final b64 = ThemeBinaryFormat.toBase64(bytes);
      expect(b64.isNotEmpty, isTrue);

      final decodedBytes = ThemeBinaryFormat.fromBase64(b64);
      final decoded = ThemeBinaryFormat.decode(decodedBytes);
      final slots = decoded.toThemeSlots();
      expect(
        slots.light[ThemeColorSlot.background],
        firkaCore.light.background,
      );
      expect(slots.dark[ThemeColorSlot.background], firkaCore.dark.background);
      expect(slots.light[ThemeColorSlot.accent], firkaCore.light.accent);
      expect(slots.dark[ThemeColorSlot.accent], firkaCore.dark.accent);
    });

    test('builtin theme produces a share code', () {
      final builtin = UserTheme.builtin(
        'firka',
        coreId: defaultCoreThemeId,
        gradeId: defaultGradeThemeId,
      );
      expect(builtin.canShare, isTrue);
      final code = builtin.shareCode;
      expect(code.isNotEmpty, isTrue);

      // the code round-trips back to valid binary data
      final decoded = ThemeBinaryFormat.decodeFromBase64(code);
      expect(decoded.gradeColors.length, 5);
      final slots = decoded.toThemeSlots();
      expect(slots.light[ThemeColorSlot.accent], firkaCore.light.accent);
    });

    test('custom theme without code cannot share', () {
      final custom = UserTheme(
        id: 'custom_1',
        name: 'empty',
        origin: ThemeOrigin.own,
        swatch: const [Colors.red, Colors.white, Colors.black],
      );
      expect(custom.canShare, isFalse);
    });

    test('custom theme with code can share', () {
      final bytes = ThemeBinaryFormat.encodeCoreTheme(
        firkaCore,
        gradeColors: _testGradeColors,
      );
      final code = ThemeBinaryFormat.toBase64(bytes);
      final custom = UserTheme(
        id: 'custom_2',
        name: 'with code',
        origin: ThemeOrigin.own,
        swatch: const [Colors.red, Colors.white, Colors.black],
        code: code,
      );
      expect(custom.canShare, isTrue);
      expect(custom.shareCode, code);
    });

    test('share url includes name and code', () {
      final bytes = ThemeBinaryFormat.encodeCoreTheme(
        firkaCore,
        gradeColors: _testGradeColors,
      );
      final code = ThemeBinaryFormat.toBase64(bytes);
      final theme = UserTheme(
        id: 'url_test',
        name: 'Teszt Téma',
        origin: ThemeOrigin.own,
        swatch: const [Colors.red, Colors.white, Colors.black],
        code: code,
      );
      final url = theme.shareUrl;
      expect(url, startsWith('https://firka.app/theme?d='));
      expect(url, contains('d=$code'));
      expect(url, contains('n='));
    });

    test('parse theme share payload from url', () {
      final code = 'abc123';
      final url = 'https://firka.app/theme?d=$code&n=My%20Theme';
      final payload = url.parseThemeSharePayload();
      expect(payload.code, code);
      expect(payload.name, 'My Theme');
      expect(payload.shareId, isEmpty);
    });

    test('an unpublished theme shares without a share id', () {
      final theme = UserTheme(
        id: 'unpublished',
        name: 'Teszt',
        origin: ThemeOrigin.own,
        swatch: const [Colors.red, Colors.white, Colors.black],
        code: 'abc123',
      );
      expect(theme.shareUrl, isNot(contains('&s=')));
    });

    test('a published theme carries both the code and the share id', () {
      final theme = UserTheme(
        id: 'published',
        name: 'Teszt',
        origin: ThemeOrigin.own,
        swatch: const [Colors.red, Colors.white, Colors.black],
        code: 'abc123',
        shareId: 'f' * 32,
      );

      // the code imports with no network, the share id keeps it up to date
      final payload = theme.shareUrl.parseThemeSharePayload();
      expect(payload.code, 'abc123');
      expect(payload.shareId, 'f' * 32);
      expect(payload.name, 'Teszt');
    });

    test('an imported theme follows the share it came from', () {
      final followed = UserTheme(
        id: 'imported',
        name: 'Teszt',
        origin: ThemeOrigin.downloaded,
        swatch: const [Colors.red, Colors.white, Colors.black],
        code: 'abc123',
        shareId: 'f' * 32,
      );
      expect(followed.followsShare, isTrue);

      final pasted = UserTheme(
        id: 'pasted',
        name: 'Teszt',
        origin: ThemeOrigin.downloaded,
        swatch: const [Colors.red, Colors.white, Colors.black],
        code: 'abc123',
      );
      expect(pasted.followsShare, isFalse);
    });

    test('sharing no longer freezes a theme', () {
      final shared = UserTheme(
        id: 'still_editable',
        name: 'Teszt',
        origin: ThemeOrigin.own,
        swatch: const [Colors.red, Colors.white, Colors.black],
        code: 'abc123',
        shareId: 'f' * 32,
      );
      expect(shared.canEdit, isTrue);
      expect(shared.canRename, isTrue);
    });

    test('parse theme share payload from plain code', () {
      final code = 'abc123';
      final payload = code.parseThemeSharePayload();
      expect(payload.code, code);
      expect(payload.name, isNull);
    });

    testWidgets('ThemeQrCard renders theme name and QR code', (tester) async {
      final bytes = ThemeBinaryFormat.encodeCoreTheme(
        firkaCore,
        gradeColors: _testGradeColors,
      );
      final b64 = ThemeBinaryFormat.toBase64(bytes);
      final userTheme = UserTheme(
        id: 'test_theme',
        name: 'Firka Green',
        origin: ThemeOrigin.own,
        swatch: const [Color(0xFFA7DC22), Colors.white, Color(0xFF1E1E1E)],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ThemeQrCard(theme: userTheme, shareData: b64),
            ),
          ),
        ),
      );

      expect(find.text('Firka Green'), findsOneWidget);
      expect(find.text('https://firka.app'), findsOneWidget);
    });
  });
}
