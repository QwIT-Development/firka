import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_brotli/flutter_brotli.dart';

class FirkaBundle extends BrotliAssetBundle {
  static const _iconPrefix = 'assets/images/icons/';
  static const _channel = MethodChannel('firka.app/main');

  @override
  Future<ByteData> load(String key) async {
    // The Android build leaves the icon previews out, they are the same
    // pictures as the launcher icons in res/mipmap.
    if (Platform.isAndroid && key.startsWith(_iconPrefix)) {
      final icon = key.substring(
        _iconPrefix.length,
        key.length - '.webp'.length,
      );
      final png = await _channel.invokeMethod<Uint8List>('app_icon_png', {
        'icon': icon,
        'size': 256,
      });
      // A copy, so data.buffer is only the PNG and not the whole reply.
      return ByteData.sublistView(Uint8List.fromList(png!));
    }
    return super.load(key);
  }
}
