import 'dart:ui' show Rect;

import 'package:firka/core/profile_picture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  final photo = img.encodePng(img.Image(width: 1200, height: 800));

  test('without a crop the middle square is kept', () async {
    final out = img.decodeJpg(await cropProfilePicture(photo, null))!;
    expect((out.width, out.height), (512, 512));
  });

  test('a small crop is not blown up', () async {
    final crop = Rect.fromLTWH(100, 100, 300, 300);
    final out = img.decodeJpg(await cropProfilePicture(photo, crop))!;
    expect((out.width, out.height), (300, 300));
  });
}
