String _two(int v) => v.toString().padLeft(2, '0');

/// 07/12/2026
String formatDay(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

/// 07/12/2026 à 23:05
String formatDateTime(DateTime d) =>
    '${formatDay(d)} à ${_two(d.hour)}:${_two(d.minute)}';
