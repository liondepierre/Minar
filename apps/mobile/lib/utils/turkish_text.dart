/// Lowercases text without turning Turkish uppercase dotted `'İ'` into
/// `'i\u0307'` (combining dot above), while still mapping ASCII `'I'` to `'i'`.
String lowerTurkishSafe(String input) =>
    input.replaceAll('İ', 'i').toLowerCase();
