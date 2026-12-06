import 'dart:math';
import '../models/investment.dart';

/// Форматирование суммы с пробелами: 1500000 -> 1 500 000
String formatMoney(num v) => v
    .round()
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ' ');

/// Форматирование даты: 05.12.2026
String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

/// Итоги по группе (компания или инвестор)
class GroupStat {
  final String name;
  final int total;
  final int count;
  final double share; // доля от общей суммы, 0..1

  const GroupStat(this.name, this.total, this.count, this.share);
}

/// Статистика по списку инвестиций
class InvestmentStats {
  final int count;
  final int total;
  final double average;
  final double median;
  final int min;
  final int max;
  final double stdDev; // выборочное стандартное отклонение
  final double q1;
  final double q3;
  final int outliers; // выбросы по правилу 1.5 * IQR
  final List<GroupStat> byCompany;
  final List<GroupStat> byInvestor;

  InvestmentStats._({
    required this.count,
    required this.total,
    required this.average,
    required this.median,
    required this.min,
    required this.max,
    required this.stdDev,
    required this.q1,
    required this.q3,
    required this.outliers,
    required this.byCompany,
    required this.byInvestor,
  });

  /// Доля трёх крупнейших компаний в общей сумме (0..1)
  double get top3CompaniesShare => byCompany.take(3).fold(0.0, (s, g) => s + g.share);

  factory InvestmentStats.from(List<Investment> items) {
    final values = items.map((e) => e.investedMoney).toList()..sort();
    final n = values.length;
    final total = values.fold<int>(0, (s, v) => s + v);
    final average = n == 0 ? 0.0 : total / n;

    double medianOf(List<int> v) {
      if (v.isEmpty) return 0;
      final m = v.length ~/ 2;
      return v.length.isOdd ? v[m].toDouble() : (v[m - 1] + v[m]) / 2;
    }

    final lower = values.sublist(0, n ~/ 2);
    final upper = values.sublist(n.isOdd ? n ~/ 2 + 1 : n ~/ 2);
    final q1 = medianOf(lower);
    final q3 = medianOf(upper);
    final iqr = q3 - q1;
    final outliers = n < 4
        ? 0
        : values.where((v) => v > q3 + 1.5 * iqr || v < q1 - 1.5 * iqr).length;

    double stdDev = 0;
    if (n > 1) {
      final sumSq = values.fold<double>(0, (s, v) => s + pow(v - average, 2));
      stdDev = sqrt(sumSq / (n - 1));
    }

    List<GroupStat> group(String Function(Investment) key) {
      final totals = <String, int>{};
      final counts = <String, int>{};
      for (final i in items) {
        final k = key(i).trim();
        totals[k] = (totals[k] ?? 0) + i.investedMoney;
        counts[k] = (counts[k] ?? 0) + 1;
      }
      final list = totals.entries
          .map((e) => GroupStat(e.key, e.value, counts[e.key]!, total == 0 ? 0 : e.value / total))
          .toList();
      list.sort((a, b) => b.total.compareTo(a.total));
      return list;
    }

    return InvestmentStats._(
      count: n,
      total: total,
      average: average,
      median: medianOf(values),
      min: n == 0 ? 0 : values.first,
      max: n == 0 ? 0 : values.last,
      stdDev: stdDev,
      q1: q1,
      q3: q3,
      outliers: outliers,
      byCompany: group((i) => i.investedTo),
      byInvestor: group((i) => i.investorName),
    );
  }
}
