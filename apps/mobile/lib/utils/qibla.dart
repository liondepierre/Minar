import 'dart:math' as math;

/// Pure offline great-circle Qibla bearing and compass math helpers.
class Qibla {
  const Qibla._();

  static const double kaabaLatitude = 21.4225;
  static const double kaabaLongitude = 39.8262;
  static const double defaultAlignmentToleranceDeg = 4.0;
  static const double _earthRadiusKm = 6371.0088;
  static const double atKaabaThresholdKm = 0.5;

  static const List<String> cardinalKeys = [
    'N',
    'NE',
    'E',
    'SE',
    'S',
    'SW',
    'W',
    'NW',
  ];

  /// Returns true when coordinates are finite and within valid WGS84 bounds.
  static bool isValidCoordinates(double latitude, double longitude) {
    return latitude.isFinite &&
        longitude.isFinite &&
        latitude >= -90.0 &&
        latitude <= 90.0 &&
        longitude >= -180.0 &&
        longitude <= 180.0;
  }

  /// Normalizes any finite angle in degrees to `[0, 360)`.
  static double normalizeDegrees(double degrees) {
    final normalized = ((degrees % 360.0) + 360.0) % 360.0;
    return normalized >= 360.0 || normalized == 0.0 ? 0.0 : normalized;
  }

  /// Shortest signed angular delta from [fromDeg] to [toDeg] in `[-180, 180)`.
  static double shortestAngleDelta(double fromDeg, double toDeg) {
    return ((toDeg - fromDeg + 540.0) % 360.0) - 180.0;
  }

  /// Great-circle distance in kilometers from the given coordinates to the Kaaba.
  static double distanceToKaabaKm(double latitude, double longitude) {
    if (!isValidCoordinates(latitude, longitude)) {
      throw ArgumentError('Invalid coordinates: ($latitude, $longitude)');
    }
    final lat1 = _toRadians(latitude);
    final lat2 = _toRadians(kaabaLatitude);
    final dLat = lat2 - lat1;
    final dLon = _toRadians(kaabaLongitude - longitude);

    final sinHalfLat = math.sin(dLat / 2.0);
    final sinHalfLon = math.sin(dLon / 2.0);
    final a = (sinHalfLat * sinHalfLat) +
        math.cos(lat1) * math.cos(lat2) * (sinHalfLon * sinHalfLon);
    final c = 2.0 * math.atan2(math.sqrt(a), math.sqrt(math.max(0.0, 1.0 - a)));
    return _earthRadiusKm * c;
  }

  /// True when the location is effectively at the Kaaba (within [atKaabaThresholdKm]).
  static bool isAtKaaba(double latitude, double longitude) {
    return distanceToKaabaKm(latitude, longitude) < atKaabaThresholdKm;
  }

  /// Initial great-circle bearing in degrees clockwise from true north `[0, 360)`.
  ///
  /// Returns `null` when coordinates are invalid. At geographic poles, returns
  /// due south (`180`) from the North Pole and due north (`0`) from the South Pole.
  static double? tryBearingFrom(double latitude, double longitude) {
    if (!isValidCoordinates(latitude, longitude)) return null;
    if (latitude >= 89.9999) return 180.0;
    if (latitude <= -89.9999) return 0.0;

    final lat1 = _toRadians(latitude);
    final lon1 = _toRadians(longitude);
    final lat2 = _toRadians(kaabaLatitude);
    final lon2 = _toRadians(kaabaLongitude);
    final dLon = lon2 - lon1;

    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    if (x == 0.0 && y == 0.0) return 0.0;

    return normalizeDegrees(_toDegrees(math.atan2(y, x)));
  }

  /// Returns true when [headingDeg] is within [toleranceDeg] of [qiblaBearingDeg].
  static bool isAligned(
    double headingDeg,
    double qiblaBearingDeg, {
    double toleranceDeg = defaultAlignmentToleranceDeg,
  }) {
    return shortestAngleDelta(headingDeg, qiblaBearingDeg).abs() <= toleranceDeg;
  }

  /// Maps any bearing in degrees to one of the 8 cardinal keys (`N`..`NW`).
  static String cardinalKey(double degrees) {
    final index = ((normalizeDegrees(degrees) + 22.5) ~/ 45) % 8;
    return cardinalKeys[index];
  }

  /// Rounds a bearing to a whole degree in `[0, 359]`.
  static int roundedDegrees(double degrees) {
    final rounded = normalizeDegrees(degrees).round();
    return rounded == 360 ? 0 : rounded;
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;
  static double _toDegrees(double radians) => radians * 180.0 / math.pi;
}
