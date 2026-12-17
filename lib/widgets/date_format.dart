String _two(int v) => v.toString().padLeft(2, '0');

/// 07/12/2026
String formatDay(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

/// 07/12/2026 à 23:05
String formatDateTime(DateTime d) =>
    '${formatDay(d)} à ${_two(d.hour)}:${_two(d.minute)}';

const _monthsShort = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', //
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
];
const _monthsLong = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin', //
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
];

/// 17 déc.
String formatShortDay(DateTime d) => '${d.day} ${_monthsShort[d.month - 1]}';

/// 17 déc. 2026
String formatShortDate(DateTime d) => '${formatShortDay(d)} ${d.year}';

/// 17 décembre
String formatLongDay(DateTime d) => '${d.day} ${_monthsLong[d.month - 1]}';

/// « Aujourd’hui », « Hier » ou « 15 déc. » (relatif à [now]).
String formatRelativeDay(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = DateTime(n.year, n.month, n.day)
      .difference(DateTime(d.year, d.month, d.day))
      .inDays;
  if (diff == 0) return 'Aujourd’hui';
  if (diff == 1) return 'Hier';
  return d.year == n.year ? formatShortDay(d) : formatShortDate(d);
}
