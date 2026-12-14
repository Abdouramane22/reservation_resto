/// Clés de jour `yyyy-MM-dd` (heure locale du téléphone).

String dateKeyOf(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime parseDateKey(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

final RegExp _dateKeyRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
bool isValidDateKey(String key) => _dateKeyRe.hasMatch(key);

String todayKey([DateTime? now]) => dateKeyOf(now ?? DateTime.now());

/// Les [n] derniers jours, du plus ancien à aujourd'hui inclus.
List<String> lastDayKeys(int n, {DateTime? now}) {
  final today = dayOnly(now ?? DateTime.now());
  return [
    for (var i = n - 1; i >= 0; i--)
      dateKeyOf(DateTime(today.year, today.month, today.day - i)),
  ];
}

/// Date + [offsetDays] jours (en conservant minuit local).
DateTime addDays(DateTime d, int offsetDays) =>
    DateTime(d.year, d.month, d.day + offsetDays);

/// Convertit un Timestamp Firestore, un DateTime ou une chaîne ISO en
/// DateTime, sans dépendre du plugin Firestore (modèles testables en Dart pur).
DateTime? readDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  try {
    final converted = (value as dynamic).toDate();
    if (converted is DateTime) return converted;
  } catch (_) {}
  return null;
}
