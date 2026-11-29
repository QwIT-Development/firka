import 'dart:typed_data';
import 'package:firka_common/ui/theme/core_theme.dart';
import 'package:firka_common/ui/theme/theme_binary_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ThemeBinaryFormat varint tests', () {
    test('encodes and decodes 0 (version 0) as a single byte 0x00', () {
      final builder = BytesBuilder();
      ThemeBinaryFormat.writeVarint(builder, 0);
      final bytes = builder.takeBytes();

      expect(bytes.length, 1);
      expect(bytes[0], 0x00);

      final (value, bytesRead) = ThemeBinaryFormat.readVarint(bytes, 0);
      expect(value, 0);
      expect(bytesRead, 1);
    });

    test('encodes and decodes multi-byte varints', () {
      for (final testVal in [1, 63, 127, 128, 255, 300, 16384, 2097151]) {
        final builder = BytesBuilder();
        ThemeBinaryFormat.writeVarint(builder, testVal);
        final bytes = builder.takeBytes();

        final (decoded, bytesRead) = ThemeBinaryFormat.readVarint(bytes, 0);
        expect(decoded, testVal);
        expect(bytesRead, bytes.length);
      }
    });

    test('throws on negative varint', () {
      final builder = BytesBuilder();
      expect(
        () => ThemeBinaryFormat.writeVarint(builder, -1),
        throwsArgumentError,
      );
    });
  });

  group('ThemeBinaryFormat color encoding', () {
    final lightMap = {
      for (final slot in ThemeColorSlot.values)
        slot: Color((0xFF000000 + slot.index * 0x0F0F0F) & 0xFFFFFFFF),
    };
    final darkMap = {
      for (final slot in ThemeColorSlot.values)
        slot: Color((0xFF111111 + slot.index * 0x0E0E0E) & 0xFFFFFFFF),
    };
    const grades = [
      Color(0xFFFF54A1),
      Color(0xFFFFA046),
      Color(0xFFF9CF00),
      Color(0xFF92EA3B),
      Color(0xFF22CCAD),
    ];
    const gradientLight = [Color(0xFFFAFFF0), Color(0xFFE8F7C8)];
    const gradientDark = [
      Color(0xFF0D1202),
      Color(0xFF1A2405),
      Color(0x80000000),
    ];

    test('stores colors as 4 raw ARGB bytes after the version', () {
      final bytes = ThemeBinaryFormat.encodeFullTheme(
        light: {ThemeColorSlot.accent: const Color(0xFFFF0000)},
        dark: {ThemeColorSlot.accent: const Color(0x8000FF00)},
        gradeColors: grades,
      );

      expect(bytes[0], ThemeBinaryFormat.currentVersion);
      // the first light slot, then (after the other 15) the first dark slot
      expect(bytes.sublist(1, 5), equals([0xFF, 0xFF, 0x00, 0x00]));
      expect(bytes.sublist(65, 69), equals([0x80, 0x00, 0xFF, 0x00]));
    });

    test('round-trips a complete theme', () {
      final bytes = ThemeBinaryFormat.encodeFullTheme(
        light: lightMap,
        dark: darkMap,
        gradeColors: grades,
        gradientLight: gradientLight,
        gradientDark: gradientDark,
      );

      // version, 32 slots, 5 grades, two counts and 2 + 3 stops
      expect(bytes.length, 1 + 32 * 4 + 5 * 4 + 1 + 2 * 4 + 1 + 3 * 4);

      final decoded = ThemeBinaryFormat.decode(bytes);
      expect(decoded.version, ThemeBinaryFormat.currentVersion);
      expect(decoded.gradeColors, equals(grades));
      expect(decoded.gradientLight, equals(gradientLight));
      expect(decoded.gradientDark, equals(gradientDark));

      final slots = decoded.toThemeSlots();
      for (final slot in ThemeColorSlot.values) {
        expect(slots.light[slot], lightMap[slot]);
        expect(slots.dark[slot], darkMap[slot]);
      }
    });

    test('a theme without gradients round-trips with empty gradients', () {
      final decoded = ThemeBinaryFormat.decode(
        ThemeBinaryFormat.encodeFullTheme(
          light: lightMap,
          dark: darkMap,
          gradeColors: grades,
        ),
      );
      expect(decoded.gradientLight, isEmpty);
      expect(decoded.gradientDark, isEmpty);
    });

    test('round-trips CoreTheme (firkaCore)', () {
      final decoded = ThemeBinaryFormat.decode(
        ThemeBinaryFormat.encodeCoreTheme(firkaCore, gradeColors: grades),
      );

      final slots = decoded.toThemeSlots();
      expect(slots.light[ThemeColorSlot.accent], firkaCore.light.accent);
      expect(
        slots.light[ThemeColorSlot.background],
        firkaCore.light.background,
      );
      expect(slots.dark[ThemeColorSlot.accent], firkaCore.dark.accent);
      expect(slots.dark[ThemeColorSlot.background], firkaCore.dark.background);
    });

    test('refuses a theme with the wrong number of grade colors', () {
      expect(
        () => ThemeBinaryFormat.encodeFullTheme(
          light: lightMap,
          dark: darkMap,
          gradeColors: grades.take(3).toList(),
        ),
        throwsArgumentError,
      );
    });

    test('refuses everything that is not a complete theme of this version', () {
      final good = ThemeBinaryFormat.encodeFullTheme(
        light: lightMap,
        dark: darkMap,
        gradeColors: grades,
        gradientLight: gradientLight,
      );

      expect(
        () => ThemeBinaryFormat.decode(Uint8List(0)),
        throwsFormatException,
      );
      // an old three color code
      expect(
        () => ThemeBinaryFormat.decode(
          Uint8List.fromList([0x00, 0xFF, 0x00, 0x00, 0xFF, 0xFF, 0xFF, 0xFF]),
        ),
        throwsFormatException,
      );
      // another version
      expect(
        () =>
            ThemeBinaryFormat.decode(Uint8List.fromList([2, ...good.skip(1)])),
        throwsFormatException,
      );
      // cut short and with extra bytes
      expect(
        () => ThemeBinaryFormat.decode(good.sublist(0, good.length - 2)),
        throwsFormatException,
      );
      expect(
        () => ThemeBinaryFormat.decode(Uint8List.fromList([...good, 0])),
        throwsFormatException,
      );
    });

    test('Base64 and URL-safe serialization', () {
      final bytes = ThemeBinaryFormat.encodeFullTheme(
        light: lightMap,
        dark: darkMap,
        gradeColors: grades,
        gradientLight: gradientLight,
      );
      final b64 = ThemeBinaryFormat.toBase64(bytes);

      expect(b64.contains('/'), isFalse);
      expect(b64.contains('+'), isFalse);
      expect(b64.contains('='), isFalse);

      final decoded = ThemeBinaryFormat.decodeFromBase64(b64);
      expect(decoded.version, ThemeBinaryFormat.currentVersion);
      expect(decoded.gradientLight, equals(gradientLight));
    });
  });
}
