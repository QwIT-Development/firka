import 'dart:ffi';

import 'package:flutter_brotli/flutter_brotli.dart';
import 'package:isar_community/isar.dart';

/// Points Isar at the libisar.so a release build unpacked. Call it before the
/// first Isar.open in each isolate.
///
/// Release builds ship libisar.so compressed. It has no soname, so Isar cannot
/// find the unpacked copy by name and needs its full path.
Future<void> useUnpackedIsarCore() async {
  final path = await FlutterBrotli.nativeLibraryPath('libisar.so');
  if (path != null) {
    await Isar.initializeIsarCore(libraries: {Abi.current(): path});
  }
}
