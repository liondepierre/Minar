import 'turkish_text.dart';

/// Pure offline tabular Islamic calendar & upcoming Hijri events helper.
///
/// Uses integer Julian Day Number (JDN) arithmetic (civil/Kuwaiti epoch
/// `1948439`) with zero external dependencies and zero network calls.
class HijriDate {
  final int year;
  final int month;
  final int day;

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  int compareMonthDay(int otherMonth, int otherDay) {
    if (month != otherMonth) return month.compareTo(otherMonth);
    return day.compareTo(otherDay);
  }

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$day/$month/$year AH';
}

/// Stable keys for Minar's 11 offline Hijri observances (all 5 Kandil nights included).
enum HijriEventKey {
  islamicNewYear,
  ashura,
  mawlid,
  regaip,
  israMiraj,
  midShaban,
  ramadanStart,
  laylatAlQadr,
  eidAlFitr,
  arafah,
  eidAlAdha,
}

class HijriEvent {
  final HijriEventKey key;
  final HijriDate hijriDate;
  final DateTime estimatedDateUtc;
  final int daysAway;
  final bool isToday;

  const HijriEvent({
    required this.key,
    required this.hijriDate,
    required this.estimatedDateUtc,
    required this.daysAway,
    required this.isToday,
  });
}

class HijriEvents {
  const HijriEvents._();

  // Regional / tradition-specific observances (4 Kandil nights & Mawlid).
  static const Set<HijriEventKey> regionalEvents = {
    HijriEventKey.mawlid,
    HijriEventKey.regaip,
    HijriEventKey.israMiraj,
    HijriEventKey.midShaban,
  };

  // (key, hijriMonth, hijriDay)
  static const List<(HijriEventKey, int, int)> fixedEventSpecs = [
    (HijriEventKey.islamicNewYear, 1, 1),
    (HijriEventKey.ashura, 1, 10),
    (HijriEventKey.mawlid, 3, 12),
    (HijriEventKey.israMiraj, 7, 27),
    (HijriEventKey.midShaban, 8, 15),
    (HijriEventKey.ramadanStart, 9, 1),
    (HijriEventKey.laylatAlQadr, 9, 27),
    (HijriEventKey.eidAlFitr, 10, 1),
    (HijriEventKey.arafah, 12, 9),
    (HijriEventKey.eidAlAdha, 12, 10),
  ];

  /// Converts a Gregorian calendar date to an integer Julian Day Number.
  static int gregorianToJdn(int year, int month, int day) {
    final a = (14 - month) ~/ 12;
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        ((153 * m + 2) ~/ 5) +
        365 * y +
        (y ~/ 4) -
        (y ~/ 100) +
        (y ~/ 400) -
        32045;
  }

  /// Converts an integer Julian Day Number to a UTC midnight Gregorian date.
  static DateTime jdnToGregorianUtc(int jdn) {
    final a = jdn + 32044;
    final b = (4 * a + 3) ~/ 146097;
    final c = a - ((146097 * b) ~/ 4);
    final d = (4 * c + 3) ~/ 1461;
    final e = c - ((1461 * d) ~/ 4);
    final m = (5 * e + 2) ~/ 153;
    final day = e - ((153 * m + 2) ~/ 5) + 1;
    final month = m + 3 - 12 * (m ~/ 10);
    final year = 100 * b + d - 4800 + (m ~/ 10);
    return DateTime.utc(year, month, day);
  }

  /// Converts a tabular Hijri date to an integer Julian Day Number.
  static int hijriToJdn(int year, int month, int day) {
    return day +
        ((59 * (month - 1) + 1) ~/ 2) +
        (year - 1) * 354 +
        ((3 + 11 * year) ~/ 30) +
        1948439 -
        1;
  }

  /// Converts an integer Julian Day Number to a tabular Hijri date.
  static HijriDate jdnToHijri(int jdn) {
    final l0 = jdn - 1948439 + 10632;
    final n = (l0 - 1) ~/ 10631;
    final l1 = l0 - 10631 * n + 354;
    final j = ((10985 - l1) ~/ 5316) * ((50 * l1) ~/ 17719) +
        (l1 ~/ 5670) * ((43 * l1) ~/ 15238);
    final l2 = l1 -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final month = (24 * l2) ~/ 709;
    final day = l2 - ((709 * month) ~/ 24);
    final year = 30 * n + j - 30;
    return HijriDate(year: year, month: month, day: day);
  }

  static HijriDate gregorianToHijri(DateTime date) =>
      jdnToHijri(gregorianToJdn(date.year, date.month, date.day));

  static DateTime hijriToGregorianUtc(int year, int month, int day) =>
      jdnToGregorianUtc(hijriToJdn(year, month, day));

  static final RegExp _ahRegex = RegExp(r'\bAH\b', caseSensitive: false);
  static final RegExp _numericDateRegex =
      RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4})$');
  static final RegExp _textDateRegex = RegExp(r'^(\d{1,2})\s+(.+?)\s+(\d{4})$');
  static final RegExp _arabicTashkeelRegex = RegExp(r'[\u064B-\u065F\u0670]');
  static final RegExp _foldARegex = RegExp(r'[āàáâãäå]');
  static final RegExp _foldIRegex = RegExp(r'[īìíîïı]');
  static final RegExp _foldURegex = RegExp(r'[ūùúûü]');
  static final RegExp _foldORegex = RegExp(r'[ö]');
  static final RegExp _foldSRegex = RegExp(r'[şṣ]');
  static final RegExp _foldCRegex = RegExp(r'[ç]');
  static final RegExp _foldGRegex = RegExp(r'[ğ]');
  static final RegExp _foldHRegex = RegExp(r'[ḥ]');
  static final RegExp _foldDRegex = RegExp(r'[ḍ]');
  static final RegExp _foldTRegex = RegExp(r'[ṭ]');
  static final RegExp _foldZRegex = RegExp(r'[ẓ]');
  static final RegExp _foldAposRegex = RegExp(r"[ʿʾ'`’]");
  static final RegExp _multiSpaceRegex = RegExp(r'\s+');

  static const Map<String, int> _arabicMonths = <String, int>{
    'محرم': 1,
    'صفر': 2,
    'ربيع الأول': 3,
    'ربيع الاول': 3,
    'ربيع الثاني': 4,
    'ربيع الآخر': 4,
    'ربيع الاخر': 4,
    'جمادى الأولى': 5,
    'جمادى الاولى': 5,
    'جمادى الآخرة': 6,
    'جمادى الاخرة': 6,
    'جمادى الثانية': 6,
    'رجب': 7,
    'شعبان': 8,
    'رمضان': 9,
    'شوال': 10,
    'ذو القعدة': 11,
    'ذي القعدة': 11,
    'ذو الحجة': 12,
    'ذي الحجة': 12,
  };

  /// Parses `schedule.hijriDate` safely across Diyanet Turkish, AlAdhan
  /// diacritic English, Arabic, and numeric formats.
  static HijriDate? parseHijriDate(String? raw) {
    if (raw == null) return null;
    final cleaned = raw
        .trim()
        .replaceAll(_ahRegex, '')
        .replaceAll('هـ', '')
        .trim();
    if (cleaned.isEmpty) return null;

    // Numeric format: e.g. 11/07/1448 or 11-7-1448
    final numeric = _numericDateRegex.firstMatch(cleaned);
    if (numeric != null) {
      final d = int.tryParse(numeric.group(1)!);
      final m = int.tryParse(numeric.group(2)!);
      final y = int.tryParse(numeric.group(3)!);
      if (d != null &&
          m != null &&
          y != null &&
          m >= 1 &&
          m <= 12 &&
          d >= 1 &&
          d <= 30) {
        return HijriDate(year: y, month: m, day: d);
      }
    }

    // Text format: "<day> <month name...> <year>"
    final text = _textDateRegex.firstMatch(cleaned);
    if (text == null) return null;

    final d = int.tryParse(text.group(1)!);
    final monthRaw = text.group(2)!;
    final y = int.tryParse(text.group(3)!);
    if (d == null || y == null || d < 1 || d > 30 || y < 1000 || y > 2000) {
      return null;
    }

    final m = _parseMonthNumber(monthRaw);
    if (m == null) return null;
    return HijriDate(year: y, month: m, day: d);
  }

  /// Computes the clamped `[-1, +1]` day offset between an anchored Hijri date
  /// and tabular `gregorianToHijri(today)` so estimates stay aligned with home.
  ///
  /// Handles tabular overflow when a sighted calendar assigns day 30 to a
  /// 29-day tabular month (e.g. 30 Sha'ban or non-leap 30 Dhu al-Hijjah).
  static int computeAnchorOffsetDays({
    required DateTime todayUtc,
    HijriDate? anchor,
  }) {
    if (anchor == null) return 0;
    final rawDiff = _rawAnchorDiffDays(todayUtc: todayUtc, anchor: anchor);
    return rawDiff.clamp(-1, 1);
  }

  static int _rawAnchorDiffDays({
    required DateTime todayUtc,
    required HijriDate anchor,
  }) {
    final anchorJdn = hijriToJdn(anchor.year, anchor.month, anchor.day);
    final tabular = jdnToHijri(anchorJdn);
    final overflows = tabular.month != anchor.month || tabular.year != anchor.year;
    final tabularForAnchor = jdnToGregorianUtc(anchorJdn);
    return todayUtc.difference(tabularForAnchor).inDays + (overflows ? 1 : 0);
  }

  /// Returns upcoming Hijri events sorted chronologically from [today].
  ///
  /// When [includeRegional] is `false`, omits the 4 regional Kandil nights
  /// (Mawlid, Regaip, Isra & Mi'raj, Mid-Sha'ban), returning only the core 7.
  ///
  /// Uses UTC midnights for DST-safe day diffs and compares `(month, day)`
  /// against the anchored Hijri date when determining Today / rollover.
  static List<HijriEvent> upcomingEvents({
    required DateTime today,
    String? anchoredHijriString,
    bool includeRegional = true,
  }) {
    final todayUtc = DateTime.utc(today.year, today.month, today.day);
    final parsedAnchorRaw = parseHijriDate(anchoredHijriString);
    final parsedAnchor = parsedAnchorRaw != null &&
            _rawAnchorDiffDays(todayUtc: todayUtc, anchor: parsedAnchorRaw).abs() <= 2
        ? parsedAnchorRaw
        : null;
    final currentHijri = parsedAnchor ?? gregorianToHijri(todayUtc);
    final offsetDays = computeAnchorOffsetDays(
      todayUtc: todayUtc,
      anchor: parsedAnchor,
    );

    final events = <HijriEvent>[];

    for (final (key, eventMonth, eventDay) in fixedEventSpecs) {
      if (!includeRegional && regionalEvents.contains(key)) continue;
      final cmp = currentHijri.compareMonthDay(eventMonth, eventDay);
      if (cmp == 0) {
        events.add(HijriEvent(
          key: key,
          hijriDate: HijriDate(
            year: currentHijri.year,
            month: eventMonth,
            day: eventDay,
          ),
          estimatedDateUtc: todayUtc,
          daysAway: 0,
          isToday: true,
        ));
        continue;
      }

      // Event earlier than today's anchored Hijri (month, day) rolls to next year.
      final targetYear = cmp < 0 ? currentHijri.year : currentHijri.year + 1;
      final estimated = hijriToGregorianUtc(targetYear, eventMonth, eventDay)
          .add(Duration(days: offsetDays));
      final daysAway = estimated.difference(todayUtc).inDays;
      final safeDaysAway = daysAway < 1 ? 1 : daysAway;
      final safeEstimated =
          daysAway < 1 ? todayUtc.add(const Duration(days: 1)) : estimated;

      events.add(HijriEvent(
        key: key,
        hijriDate: HijriDate(
          year: targetYear,
          month: eventMonth,
          day: eventDay,
        ),
        estimatedDateUtc: safeEstimated,
        daysAway: safeDaysAway,
        isToday: false,
      ));
    }

    // Floating event: Regaip Kandili (Thursday evening before first Friday of Rajab).
    if (includeRegional) {
      events.add(
        _computeRegaipEvent(
          todayUtc: todayUtc,
          currentHijri: currentHijri,
          offsetDays: offsetDays,
        ),
      );
    }

    events.sort((a, b) {
      final diff = a.daysAway.compareTo(b.daysAway);
      if (diff != 0) return diff;
      return a.key.index.compareTo(b.key.index);
    });

    return events;
  }

  /// Thursday evening immediately preceding the first Friday of Rajab.
  static HijriEvent _computeRegaipEvent({
    required DateTime todayUtc,
    required HijriDate currentHijri,
    required int offsetDays,
  }) {
    for (final candidateYear in [currentHijri.year, currentHijri.year + 1]) {
      final rajab1Utc = hijriToGregorianUtc(candidateYear, 7, 1)
          .add(Duration(days: offsetDays));
      final daysToFirstFriday = (DateTime.friday - rajab1Utc.weekday + 7) % 7;
      final firstFridayUtc = rajab1Utc.add(Duration(days: daysToFirstFriday));
      final regaipUtc = firstFridayUtc.subtract(const Duration(days: 1));
      final diff = regaipUtc.difference(todayUtc).inDays;

      if (diff >= 0) {
        final tabularForRegaip =
            jdnToHijri(gregorianToJdn(regaipUtc.year, regaipUtc.month, regaipUtc.day) - offsetDays);
        return HijriEvent(
          key: HijriEventKey.regaip,
          hijriDate: tabularForRegaip,
          estimatedDateUtc: regaipUtc,
          daysAway: diff,
          isToday: diff == 0,
        );
      }
    }

    // Defensive fallback (unreachable with consecutive candidate years).
    final rajab1Utc = hijriToGregorianUtc(currentHijri.year + 1, 7, 1)
        .add(Duration(days: offsetDays));
    return HijriEvent(
      key: HijriEventKey.regaip,
      hijriDate: HijriDate(year: currentHijri.year + 1, month: 7, day: 1),
      estimatedDateUtc: rajab1Utc,
      daysAway: rajab1Utc.difference(todayUtc).inDays.clamp(0, 999),
      isToday: false,
    );
  }

  static int? _parseMonthNumber(String raw) {
    final lower = lowerTurkishSafe(raw);

    // Direct Arabic month check before ASCII transliteration folding.
    final arabicNorm = raw.replaceAll(_arabicTashkeelRegex, '').trim();
    if (_arabicMonths.containsKey(arabicNorm)) return _arabicMonths[arabicNorm];

    // Fold Turkish/AlAdhan/Arabic transliteration diacritics into plain ASCII.
    final folded = lower
        .replaceAll(_foldARegex, 'a')
        .replaceAll(_foldIRegex, 'i')
        .replaceAll(_foldURegex, 'u')
        .replaceAll(_foldORegex, 'o')
        .replaceAll(_foldSRegex, 's')
        .replaceAll(_foldCRegex, 'c')
        .replaceAll(_foldGRegex, 'g')
        .replaceAll(_foldHRegex, 'h')
        .replaceAll(_foldDRegex, 'd')
        .replaceAll(_foldTRegex, 't')
        .replaceAll(_foldZRegex, 'z')
        .replaceAll(_foldAposRegex, '')
        .replaceAll('-', ' ')
        .replaceAll(_multiSpaceRegex, ' ')
        .trim();

    if (folded.startsWith('muhar')) return 1;
    if (folded.startsWith('saf') || folded.startsWith('sefer')) return 2;
    if (folded.startsWith('shaw') || folded.startsWith('schaww') || folded.startsWith('sev')) return 10;
    if ((folded.startsWith('rabi') || folded.startsWith('rebi')) &&
        (folded.contains('evvel') ||
            folded.contains('awwal') ||
            folded.contains('awal'))) {
      return 3;
    }
    if ((folded.startsWith('rabi') || folded.startsWith('rebi')) &&
        (folded.contains('thani') || folded.contains('sani') || folded.contains('ahir') || folded.contains('akhir'))) {
      return 4;
    }
    if ((folded.startsWith('jum') || folded.startsWith('cem') || folded.startsWith('dschum')) &&
        (folded.contains('ula') || folded.contains('evvel') || folded.contains('awal') || folded.contains('awwal') || folded.contains('first'))) {
      return 5;
    }
    if ((folded.startsWith('jum') || folded.startsWith('cem') || folded.startsWith('dschum')) &&
        (folded.contains('akhir') || folded.contains('achir') || folded.contains('ahir') || folded.contains('thani') || folded.contains('sani') || folded.contains('second'))) {
      return 6;
    }
    if (folded.startsWith('raj') || folded.startsWith('radsch') || folded.startsWith('rec')) return 7;
    if (folded.startsWith('sha b') || folded.startsWith('shab') || folded.startsWith('schab') || folded.startsWith('saban')) {
      return 8;
    }
    if (folded.startsWith('ram')) return 9;
    if (folded.contains('qad') || folded.contains('kad')) return 11;
    if (folded.contains('hij') || folded.contains('hiddsch') || folded.contains('hic')) return 12;
    return null;
  }
}
