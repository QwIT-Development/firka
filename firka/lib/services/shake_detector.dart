import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// calls [onShake] when the phone is shaken: a few hard jolts within a second.
class ShakeDetector {
  static const _gravity = 9.81;

  /// how far the pull may be from gravity (m/s²) before it counts as a jolt
  static const _joltThreshold = 14.0;
  static const _joltsNeeded = 3;
  static const _window = Duration(milliseconds: 1000);

  /// two samples of one jolt are one jolt
  static const _minGap = Duration(milliseconds: 120);
  static const _cooldown = Duration(seconds: 3);

  final VoidCallback onShake;
  final _jolts = <DateTime>[];
  StreamSubscription<AccelerometerEvent>? _subscription;
  DateTime? _lastShake;

  ShakeDetector(this.onShake);

  void start() {
    _subscription ??=
        accelerometerEventStream(
          samplingPeriod: SensorInterval.gameInterval,
        ).listen(
          (event) => handle(event.x, event.y, event.z, DateTime.now()),
          onError: (_) {},
        );
  }

  void stop() {
    _subscription?.cancel();
    _subscription = null;
    _jolts.clear();
  }

  @visibleForTesting
  void handle(double x, double y, double z, DateTime now) {
    final pull = math.sqrt(x * x + y * y + z * z);
    if ((pull - _gravity).abs() < _joltThreshold) return;
    final last = _lastShake;
    if (last != null && now.difference(last) < _cooldown) return;
    if (_jolts.isNotEmpty && now.difference(_jolts.last) < _minGap) return;

    _jolts
      ..add(now)
      ..removeWhere((jolt) => now.difference(jolt) > _window);
    if (_jolts.length >= _joltsNeeded) {
      _jolts.clear();
      _lastShake = now;
      onShake();
    }
  }
}
