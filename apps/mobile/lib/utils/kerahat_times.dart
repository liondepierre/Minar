import '../models/prayer_schedule.dart';
import '../models/prayer_type.dart';

/// Identifies one of the three standard Diyanet/Hanafi Kerahat (disliked) windows.
enum KerahatWindowType {
  afterSunrise,
  beforeDhuhr,
  beforeMaghrib,
}

/// Immutable time window `[start, end)` during which voluntary prayers are disliked.
class KerahatWindow {
  final KerahatWindowType type;
  final DateTime start;
  final DateTime end;

  const KerahatWindow({
    required this.type,
    required this.start,
    required this.end,
  });

  Duration get duration => end.difference(start);

  /// Half-open active check: active when `now >= start && now < end`.
  bool isActiveAt(DateTime now) => !now.isBefore(start) && now.isBefore(end);

  /// Remaining time until [end] when active at [now], otherwise `null`.
  Duration? remainingFrom(DateTime now) =>
      isActiveAt(now) ? end.difference(now) : null;
}

/// Pure, stateless offline calculator for today's three Kerahat windows.
class KerahatTimes {
  const KerahatTimes._();

  /// Post-Sunrise (İşrak): `sunrise` -> `sunrise + 45 min`.
  static const Duration afterSunriseDuration = Duration(minutes: 45);

  /// Pre-Dhuhr (İstiva): `dhuhr - 15 min` -> `dhuhr`.
  static const Duration beforeDhuhrDuration = Duration(minutes: 15);

  /// Pre-Maghrib (İsfirar): `maghrib - 45 min` -> `maghrib`.
  static const Duration beforeMaghribDuration = Duration(minutes: 45);

  static final Expando<List<KerahatWindow>> _windowsCache = Expando();

  /// Computes today's clamped, non-overlapping Kerahat windows from [schedule].
  ///
  /// Any window whose clamped duration is `<= 0` (e.g., extreme high-latitude
  /// winter schedules) is omitted.
  static List<KerahatWindow> windowsFor(PrayerSchedule? schedule) {
    if (schedule == null || schedule.items.isEmpty) return const [];

    final cached = _windowsCache[schedule];
    if (cached != null) return cached;

    final sunrise = _timeFor(schedule, PrayerType.sunrise);
    final dhuhr = _timeFor(schedule, PrayerType.dhuhr);
    final asr = _timeFor(schedule, PrayerType.asr);
    final maghrib = _timeFor(schedule, PrayerType.maghrib);

    if (sunrise == null || dhuhr == null || asr == null || maghrib == null) {
      return const [];
    }

    final windows = <KerahatWindow>[];

    // Compute pre-Dhuhr first so post-Sunrise can clamp cleanly before it.
    final preDhuhrStart = _later(sunrise, dhuhr.subtract(beforeDhuhrDuration));
    final hasPreDhuhr = dhuhr.isAfter(preDhuhrStart);

    // 1. After Sunrise (İşrak), clamped <= pre-Dhuhr start.
    final afterSunriseEnd =
        _earlier(sunrise.add(afterSunriseDuration), preDhuhrStart);
    if (afterSunriseEnd.isAfter(sunrise)) {
      windows.add(KerahatWindow(
        type: KerahatWindowType.afterSunrise,
        start: sunrise,
        end: afterSunriseEnd,
      ));
    }

    // 2. Before Dhuhr (İstiva).
    if (hasPreDhuhr) {
      windows.add(KerahatWindow(
        type: KerahatWindowType.beforeDhuhr,
        start: preDhuhrStart,
        end: dhuhr,
      ));
    }

    // 3. Before Maghrib (İsfirar), clamped >= asr (and >= dhuhr defensively).
    final preMaghribStart = _later(
      _later(asr, dhuhr),
      maghrib.subtract(beforeMaghribDuration),
    );
    if (maghrib.isAfter(preMaghribStart)) {
      windows.add(KerahatWindow(
        type: KerahatWindowType.beforeMaghrib,
        start: preMaghribStart,
        end: maghrib,
      ));
    }

    final result = List<KerahatWindow>.unmodifiable(windows);
    _windowsCache[schedule] = result;
    return result;
  }

  /// Returns the currently active Kerahat window at [now], or `null` otherwise.
  static KerahatWindow? activeWindow(PrayerSchedule? schedule, DateTime now) {
    for (final window in windowsFor(schedule)) {
      if (window.isActiveAt(now)) return window;
    }
    return null;
  }

  /// Formats a window endpoint as zero-padded `HH:mm`.
  static String formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static DateTime? _timeFor(PrayerSchedule schedule, PrayerType type) {
    for (final item in schedule.items) {
      if (item.type == type) return item.dateTime;
    }
    return null;
  }

  static DateTime _later(DateTime a, DateTime b) => a.isAfter(b) ? a : b;
  static DateTime _earlier(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
}
