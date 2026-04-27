class YearMonth {
  final int year;
  final int month;

  const YearMonth(this.year, this.month);

  factory YearMonth.now() {
    final now = DateTime.now();
    return YearMonth(now.year, now.month);
  }

  factory YearMonth.parse(String value) {
    final parts = value.split('-');
    return YearMonth(int.parse(parts[0]), int.parse(parts[1]));
  }

  String toKey() => '$year-${month.toString().padLeft(2, '0')}';

  YearMonth addMonths(int count) {
    var y = year;
    var m = month + count;
    while (m > 12) { m -= 12; y++; }
    while (m < 1)  { m += 12; y--; }
    return YearMonth(y, m);
  }

  String toDisplay() {
    const months = [
      'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
      'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic',
    ];
    return '${months[month - 1]} ${year.toString().substring(2)}';
  }

  String toAbbr() {
    const months = [
      'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
      'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC',
    ];
    return months[month - 1];
  }

  String get shortYear => year.toString().substring(2);

  bool isAfterOrEqual(YearMonth other) =>
      year > other.year || (year == other.year && month >= other.month);

  @override
  bool operator ==(Object other) =>
      other is YearMonth && year == other.year && month == other.month;

  @override
  int get hashCode => Object.hash(year, month);
}
