enum CalculationMethod {
  diyanet(13, 'Diyanet (Türkiye / Europe)'),
  mwl(3, 'Muslim World League'),
  isna(2, 'ISNA (North America)'),
  makkah(4, 'Umm Al-Qura (Makkah)'),
  egypt(5, 'Egyptian General Authority'),
  karachi(1, 'Karachi (South Asia)'),
  moonsighting(15, 'Moonsighting Committee'),
  uoif(12, 'UOIF (France)'),
  singapore(11, 'MUIS (Singapore)'),
  jakim(17, 'JAKIM (Malaysia)'),
  kemenag(20, 'Kemenag (Indonesia)');

  final int id;
  final String title;

  const CalculationMethod(this.id, this.title);

  static CalculationMethod fromId(int? id) {
    if (id == null) return CalculationMethod.diyanet;
    return CalculationMethod.values.firstWhere(
      (m) => m.id == id,
      orElse: () => CalculationMethod.diyanet,
    );
  }

  static CalculationMethod recommendedForCountry(String? country) {
    final c = (country ?? '').trim().toLowerCase();
    if (c.isEmpty) return CalculationMethod.diyanet;
    if (c.contains('turk') || c.contains('türk')) {
      return CalculationMethod.diyanet;
    }
    if (c == 'us' ||
        c == 'usa' ||
        c.contains('united states') ||
        c.contains('canada')) {
      return CalculationMethod.isna;
    }
    if (c.contains('saudi')) return CalculationMethod.makkah;
    if (c.contains('egypt') || c.contains('misir') || c.contains('mısır')) {
      return CalculationMethod.egypt;
    }
    if (c.contains('pakistan') ||
        c.contains('india') ||
        c.contains('bangladesh') ||
        c.contains('afghanistan')) {
      return CalculationMethod.karachi;
    }
    if (c == 'uk' ||
        c == 'gb' ||
        c.contains('united kingdom') ||
        c.contains('britain')) {
      return CalculationMethod.moonsighting;
    }
    if (c.contains('france')) return CalculationMethod.uoif;
    if (c.contains('singapore')) return CalculationMethod.singapore;
    if (c.contains('malaysia')) return CalculationMethod.jakim;
    if (c.contains('indonesia')) return CalculationMethod.kemenag;
    return CalculationMethod.diyanet;
  }
}

enum AsrMadhhab {
  standard(0),
  hanafi(1);

  final int school;
  const AsrMadhhab(this.school);

  static AsrMadhhab fromSchool(int? school) {
    return school == 1 ? AsrMadhhab.hanafi : AsrMadhhab.standard;
  }
}

enum HighLatitudeRule {
  auto(0),
  middleOfNight(1),
  oneSeventh(2),
  angleBased(3);

  final int id;
  const HighLatitudeRule(this.id);

  static HighLatitudeRule fromId(int? id) {
    return HighLatitudeRule.values.firstWhere(
      (r) => r.id == id,
      orElse: () => HighLatitudeRule.auto,
    );
  }
}
