import '../models/investment.dart';

/// Сумма и количество вложений за период (год или месяц)
class PeriodPoint {
  final DateTime date; // начало периода
  final int total;
  final int count;

  const PeriodPoint(this.date, this.total, this.count);
}

/// Вложения по годам (годы без вложений заполняются нулями)
List<PeriodPoint> groupByYear(List<Investment> items) {
  if (items.isEmpty) return [];
  final totals = <int, int>{};
  final counts = <int, int>{};
  for (final i in items) {
    final y = i.investedDate.year;
    totals[y] = (totals[y] ?? 0) + i.investedMoney;
    counts[y] = (counts[y] ?? 0) + 1;
  }
  final years = totals.keys.toList()..sort();
  return [
    for (var y = years.first; y <= years.last; y++)
      PeriodPoint(DateTime(y), totals[y] ?? 0, counts[y] ?? 0),
  ];
}

/// Вложения по месяцам (месяцы без вложений заполняются нулями)
List<PeriodPoint> groupByMonth(List<Investment> items) {
  if (items.isEmpty) return [];
  int key(DateTime d) => d.year * 12 + (d.month - 1);
  final totals = <int, int>{};
  final counts = <int, int>{};
  for (final i in items) {
    final k = key(i.investedDate);
    totals[k] = (totals[k] ?? 0) + i.investedMoney;
    counts[k] = (counts[k] ?? 0) + 1;
  }
  final keys = totals.keys.toList()..sort();
  return [
    for (var k = keys.first; k <= keys.last; k++)
      PeriodPoint(DateTime(k ~/ 12, k % 12 + 1), totals[k] ?? 0, counts[k] ?? 0),
  ];
}
