import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firka_common/ui/theme/core_theme.dart';

/// The 16 customizable color slots of a Firka theme.
enum ThemeColorSlot {
  accent,
  background,
  card,
  button,
  secondary,
  textPrimary,
  textSecondary,
  textTertiary,
  shadowColor,
  success,
  warningAccent,
  warningText,
  warningCard,
  errorAccent,
  errorText,
  errorCard,
}

/// Decoded theme binary data.
class ThemeBinaryData {
  /// format version, always [ThemeBinaryFormat.currentVersion].
  final int version;

  /// the 32 slot colors: the 16 light slots, then the 16 dark slots.
  final List<Color> colors;

  /// the five grade colors, grade 1 first.
  final List<Color> gradeColors;

  /// background gradient stops, empty when the theme has none.
  final List<Color> gradientLight;
  final List<Color> gradientDark;

  const ThemeBinaryData({
    required this.version,
    required this.colors,
    required this.gradeColors,
    required this.gradientLight,
    required this.gradientDark,
  });

  /// retrieves the color for [slot] in light mode.
  Color lightSlot(ThemeColorSlot slot) => colors[slot.index];

  /// retrieves the color for [slot] in dark mode.
  Color darkSlot(ThemeColorSlot slot) =>
      colors[ThemeColorSlot.values.length + slot.index];

  /// Extracts the full theme mapping for light and dark modes.
  ({Map<ThemeColorSlot, Color> light, Map<ThemeColorSlot, Color> dark})
  toThemeSlots() {
    return (
      light: {for (final slot in ThemeColorSlot.values) slot: lightSlot(slot)},
      dark: {for (final slot in ThemeColorSlot.values) slot: darkSlot(slot)},
    );
  }

  @override
  String toString() =>
      'ThemeBinaryData(version: $version, colors: ${colors.length})';
}

/// Binary encoder and decoder for Firka themes.
///
/// format specification, one version only:
/// 1. header: varint storing the format version, [currentVersion].
/// 2. the 32 slot colors: 16 light, then 16 dark.
/// 3. the 5 grade colors, grade 1 first.
/// 4. the light background gradient: a varint stop count, then the stops.
/// 5. the dark background gradient, the same way.
///
/// a color is 32-bit argb, 4 bytes: alpha, red, green, blue.
class ThemeBinaryFormat {
  /// the only binary format version, anything else is refused.
  static const int currentVersion = 1;

  static const int gradeColorCount = 5;

  /// more stops than the editor allows is not a theme.
  static const int maxGradientStops = 16;

  /// Encodes [value] into a standard unsigned LEB128 varint.
  static void writeVarint(BytesBuilder builder, int value) {
    if (value < 0) {
      throw ArgumentError.value(value, 'value', 'Varint must be non-negative');
    }
    var v = value;
    while (v >= 0x80) {
      builder.addByte((v & 0x7F) | 0x80);
      v >>= 7;
    }
    builder.addByte(v & 0x7F);
  }

  /// Reads a standard unsigned LEB128 varint from [bytes] starting at [offset].
  /// Returns a record of `(value, bytesRead)`.
  static (int value, int bytesRead) readVarint(
    Uint8List bytes, [
    int offset = 0,
  ]) {
    var result = 0;
    var shift = 0;
    var index = offset;

    while (index < bytes.length) {
      final byte = bytes[index++];
      result |= (byte & 0x7F) << shift;
      if ((byte & 0x80) == 0) {
        return (result, index - offset);
      }
      shift += 7;
      if (shift >= 64) {
        throw const FormatException('Varint overflow');
      }
    }
    throw const FormatException(
      'Unexpected end of buffer while reading varint',
    );
  }

  static void _writeColor(BytesBuilder builder, Color color) {
    final argb = color.toARGB32();
    builder.addByte((argb >> 24) & 0xFF);
    builder.addByte((argb >> 16) & 0xFF);
    builder.addByte((argb >> 8) & 0xFF);
    builder.addByte(argb & 0xFF);
  }

  /// decodes raw binary theme [bytes], throws a [FormatException] for anything
  /// that is not a complete theme of the current version.
  static ThemeBinaryData decode(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw const FormatException('Cannot decode empty theme bytes');
    }

    final (version, headerLength) = readVarint(bytes, 0);
    if (version != currentVersion) {
      throw FormatException('Unsupported theme version $version');
    }

    var offset = headerLength;

    List<Color> readColors(int count) {
      if (offset + count * 4 > bytes.length) {
        throw const FormatException('Theme data ends too early');
      }
      final colors = <Color>[];
      for (var i = 0; i < count; i++) {
        colors.add(
          Color.fromARGB(
            bytes[offset],
            bytes[offset + 1],
            bytes[offset + 2],
            bytes[offset + 3],
          ),
        );
        offset += 4;
      }
      return colors;
    }

    List<Color> readGradient() {
      final (count, read) = readVarint(bytes, offset);
      offset += read;
      if (count > maxGradientStops) {
        throw FormatException('Too many gradient stops ($count)');
      }
      return readColors(count);
    }

    final colors = readColors(ThemeColorSlot.values.length * 2);
    final gradeColors = readColors(gradeColorCount);
    final gradientLight = readGradient();
    final gradientDark = readGradient();
    if (offset != bytes.length) {
      throw const FormatException('Unexpected data after the theme');
    }

    return ThemeBinaryData(
      version: version,
      colors: colors,
      gradeColors: gradeColors,
      gradientLight: gradientLight,
      gradientDark: gradientDark,
    );
  }

  /// encodes a complete theme: the 16 light and 16 dark slots, the grade
  /// colors (grade 1 first) and the two background gradients.
  static Uint8List encodeFullTheme({
    required Map<ThemeColorSlot, Color> light,
    required Map<ThemeColorSlot, Color> dark,
    required List<Color> gradeColors,
    List<Color> gradientLight = const [],
    List<Color> gradientDark = const [],
  }) {
    if (gradeColors.length != gradeColorCount) {
      throw ArgumentError.value(
        gradeColors.length,
        'gradeColors',
        'A theme has $gradeColorCount grade colors',
      );
    }
    if (gradientLight.length > maxGradientStops ||
        gradientDark.length > maxGradientStops) {
      throw ArgumentError('A gradient has at most $maxGradientStops stops');
    }

    final builder = BytesBuilder(copy: false);
    writeVarint(builder, currentVersion);
    for (final slot in ThemeColorSlot.values) {
      _writeColor(builder, light[slot] ?? Colors.transparent);
    }
    for (final slot in ThemeColorSlot.values) {
      _writeColor(builder, dark[slot] ?? light[slot] ?? Colors.transparent);
    }
    for (final color in gradeColors) {
      _writeColor(builder, color);
    }
    for (final stops in [gradientLight, gradientDark]) {
      writeVarint(builder, stops.length);
      for (final color in stops) {
        _writeColor(builder, color);
      }
    }
    return builder.takeBytes();
  }

  /// Encodes a [CoreTheme] (both light and dark colors) into binary.
  static Uint8List encodeCoreTheme(
    CoreTheme theme, {
    required List<Color> gradeColors,
    List<Color> gradientLight = const [],
    List<Color> gradientDark = const [],
  }) {
    Color getSlot(CoreThemeColors c, ThemeColorSlot slot) => switch (slot) {
      ThemeColorSlot.accent => c.accent,
      ThemeColorSlot.background => c.background,
      ThemeColorSlot.card => c.card,
      ThemeColorSlot.button => c.buttonSecondaryFill,
      ThemeColorSlot.secondary => c.secondary,
      ThemeColorSlot.textPrimary => c.textPrimary,
      ThemeColorSlot.textSecondary => c.textSecondary,
      ThemeColorSlot.textTertiary => c.textTertiary,
      ThemeColorSlot.shadowColor => c.shadowColor,
      ThemeColorSlot.success => c.success,
      ThemeColorSlot.warningAccent => c.warningAccent,
      ThemeColorSlot.warningText => c.warningText,
      ThemeColorSlot.warningCard => c.warningCard,
      ThemeColorSlot.errorAccent => c.errorAccent,
      ThemeColorSlot.errorText => c.errorText,
      ThemeColorSlot.errorCard => c.errorCard,
    };

    final lightMap = {
      for (final slot in ThemeColorSlot.values)
        slot: getSlot(theme.light, slot),
    };
    final darkMap = {
      for (final slot in ThemeColorSlot.values) slot: getSlot(theme.dark, slot),
    };

    return encodeFullTheme(
      light: lightMap,
      dark: darkMap,
      gradeColors: gradeColors,
      gradientLight: gradientLight,
      gradientDark: gradientDark,
    );
  }

  /// Encodes [bytes] to Base64 (URL-safe without padding by default).
  static String toBase64(Uint8List bytes, {bool urlSafe = true}) {
    final b64 = urlSafe ? base64UrlEncode(bytes) : base64Encode(bytes);
    return urlSafe ? b64.replaceAll('=', '') : b64;
  }

  /// Decodes a Base64 or URL-safe Base64 string into binary theme bytes.
  static Uint8List fromBase64(String encoded) {
    var normalized = encoded.trim();
    final mod = normalized.length % 4;
    if (mod != 0) {
      normalized += '=' * (4 - mod);
    }
    return base64Url.decode(normalized);
  }

  /// Convenience method: Decodes a URL-safe Base64 string into [ThemeBinaryData].
  static ThemeBinaryData decodeFromBase64(String encoded) {
    final bytes = fromBase64(encoded);
    return decode(bytes);
  }
}
