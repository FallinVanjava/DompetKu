const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String localDateString(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime localDateOnly(DateTime date) =>
    DateTime(date.year, date.month, date.day);

DateTime parseLocalDate(String value) {
  final parts = value.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

String displayDate(String value) {
  final d = parseLocalDate(value);
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String displayMonth(int year, int month) => '${_months[month - 1]} $year';

String displayDay(DateTime date) {
  const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  return '${days[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]} '
      '${date.year}';
}

String shortDay(DateTime date) {
  const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  return days[date.weekday - 1];
}

String utcNow() => DateTime.now().toUtc().toIso8601String();

String monthStart(int year, int month) =>
    localDateString(DateTime(year, month, 1));

String monthEnd(int year, int month) =>
    localDateString(DateTime(year, month + 1, 0));
