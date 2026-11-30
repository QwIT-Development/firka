import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:firka/app/app_state.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' hide Color;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Side of the stored picture, sharp on the largest avatar on any screen.
const _pictureSize = 512;

/// A photo from the gallery as it is, null when the user backs out.
Future<Uint8List?> pickPhotoBytes(ImagePicker picker) async {
  // The picker scales huge camera photos down natively, so decoding and
  // cropping them stays quick
  final file = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 2048,
    maxHeight: 2048,
  );
  return file?.readAsBytes();
}

/// The square [crop] (in the photo's pixels) of [bytes], ready to store.
/// Without one the middle square is kept.
Future<Uint8List> cropProfilePicture(Uint8List bytes, Rect? crop) {
  return compute(_crop, (bytes, crop));
}

Uint8List _crop((Uint8List, Rect?) args) {
  var (bytes, crop) = args;
  // Turned like the gallery shows it, as the crop screen did
  final image = bakeOrientation(decodeImage(bytes)!);
  final side = min(image.width, image.height).toDouble();
  crop ??= Rect.fromLTWH(
    (image.width - side) / 2,
    (image.height - side) / 2,
    side,
    side,
  );
  final square = copyCrop(
    image,
    x: crop.left.round(),
    y: crop.top.round(),
    width: crop.width.round(),
    height: crop.height.round(),
  );
  final size = min(_pictureSize, square.width);
  final resized = copyResize(
    square,
    width: size,
    height: size,
    interpolation: Interpolation.cubic,
  );
  return encodeJpg(resized, quality: 90);
}

/// Stores [bytes] as the profile picture, null removes it.
Future<void> saveProfilePicture(
  AppInitialization data,
  Uint8List? bytes,
) async {
  final dataDir = await getApplicationDocumentsDirectory();
  final file = File(p.join(dataDir.path, "profile.webp"));
  if (bytes == null) {
    if (await file.exists()) await file.delete();
  } else {
    await file.writeAsBytes(bytes);
  }

  data.profilePicture = bytes;
  data.profilePictureCubit.notifyChanged();
}

/// Picks a photo and keeps its middle square, for where there is no crop
/// screen.
Future<void> pickProfilePicture(
  AppInitialization data,
  ImagePicker picker,
) async {
  final bytes = await pickPhotoBytes(picker);
  if (bytes == null) return;
  await saveProfilePicture(data, await cropProfilePicture(bytes, null));
}
