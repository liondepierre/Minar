import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Single heading sample from the native compass channel.
class CompassReading {
  const CompassReading({
    required this.isAvailable,
    required this.accuracy,
    this.heading,
    this.tiltDeg = 0.0,
    this.fieldUt,
    this.magneticInterference = false,
  });

  final bool isAvailable;

  /// Android SensorManager accuracy:
  /// `-1` unknown/unavailable, `0` unreliable, `1` low, `2` medium, `3` high.
  final int accuracy;

  /// Degrees clockwise from true north `[0, 360)` when available.
  final double? heading;

  /// Total tilt from horizontal plane in degrees (`0` = flat, `90` = vertical).
  final double tiltDeg;

  /// Raw magnetic field magnitude in microteslas (µT), when reported.
  final double? fieldUt;

  /// True when magnetic field stayed outside normal Earth range past hysteresis.
  final bool magneticInterference;

  bool get needsCalibration => isAvailable && (accuracy == 0 || accuracy == 1);
}

/// Thin wrapper around the native Android Qibla compass `EventChannel`.
///
/// Zero background overhead: the underlying native sensor listener is only
/// registered while a subscription is active.
class QiblaCompassService {
  QiblaCompassService({
    Stream<CompassReading> Function({double? latitude, double? longitude})?
        streamFactory,
  }) : _streamFactory = streamFactory;

  static const EventChannel _channel =
      EventChannel('com.minar.app/qibla_compass');

  final Stream<CompassReading> Function({double? latitude, double? longitude})?
      _streamFactory;

  Stream<CompassReading> watchHeading({double? latitude, double? longitude}) {
    final injected = _streamFactory;
    if (injected != null) {
      return injected(latitude: latitude, longitude: longitude);
    }

    if (!Platform.isAndroid) {
      return Stream.value(
        const CompassReading(isAvailable: false, accuracy: -1),
      );
    }

    final args = <String, double>{
      if (latitude != null && longitude != null) ...{
        'latitude': latitude,
        'longitude': longitude,
      },
    };

    return _channel
        .receiveBroadcastStream(args)
        .map<CompassReading>((event) {
          if (event is! Map) {
            return const CompassReading(isAvailable: false, accuracy: -1);
          }
          final available = event['available'] as bool? ?? false;
          final accuracy = (event['accuracy'] as num?)?.toInt() ?? -1;
          final heading = (event['heading'] as num?)?.toDouble();
          final tiltDeg = (event['tiltDeg'] as num?)?.toDouble() ?? 0.0;
          final fieldUt = (event['fieldUt'] as num?)?.toDouble();
          final magneticInterference =
              event['magneticInterference'] as bool? ?? false;
          if (!available || heading == null || !heading.isFinite) {
            return CompassReading(
              isAvailable: false,
              accuracy: accuracy,
              tiltDeg: tiltDeg.isFinite ? tiltDeg : 0.0,
              fieldUt: fieldUt != null && fieldUt.isFinite ? fieldUt : null,
              magneticInterference: magneticInterference,
            );
          }
          return CompassReading(
            isAvailable: true,
            accuracy: accuracy,
            heading: heading,
            tiltDeg: tiltDeg.isFinite ? tiltDeg : 0.0,
            fieldUt: fieldUt != null && fieldUt.isFinite ? fieldUt : null,
            magneticInterference: magneticInterference,
          );
        })
        .transform(
          StreamTransformer<CompassReading, CompassReading>.fromHandlers(
            handleData: (data, sink) => sink.add(data),
            handleError: (_, __, sink) => sink.add(
              const CompassReading(isAvailable: false, accuracy: -1),
            ),
          ),
        );
  }
}
