import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_brotli/flutter_brotli.dart';

class FirkaBundle extends BrotliAssetBundle {
  static const _iconPrefix = 'assets/images/icons/';
  static const _channel = MethodChannel('firka.app/main');

  // The Android build leaves the icon previews out, they are the same
  // pictures as the launcher icons in res/mipmap.
  static bool _isIcon(String key) =>
      Platform.isAndroid && key.startsWith(_iconPrefix);

  @override
  Future<ByteData> load(String key) async {
    if (_isIcon(key)) {
      return ByteData.sublistView(await _iconPng(key));
    }
    return super.load(key);
  }

  @override
  Future<ui.ImmutableBuffer> loadBuffer(String key) async {
    if (_isIcon(key)) {
      return ui.ImmutableBuffer.fromUint8List(await _iconPng(key));
    }
    return super.loadBuffer(key);
  }

  Future<Uint8List> _iconPng(String key) async {
    final icon = key.substring(_iconPrefix.length, key.length - '.webp'.length);
    final png = await _channel.invokeMethod<Uint8List>('app_icon_png', {
      'icon': icon,
      'size': 256,
    });
    // A copy, so its buffer is only the PNG and not the whole reply.
    return Uint8List.fromList(png!);
  }
}
