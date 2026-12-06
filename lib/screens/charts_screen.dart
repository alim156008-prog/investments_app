import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/investment.dart';
import '../utils/stats.dart';
import '../utils/time_series.dart';

class ChartsScreen extends StatelessWidget {
  final List<Investment> items;
  const ChartsScreen({super.key, required this.items});

  /// Короткая запись для подписей осей: 1 500 000 -> 1,5 млн
  String _compact(num v) {
    String trim(double x) {
      final s = x.toStringAsFixed(1);
      return (s.endsWith('.0') ? s.substring(0, s.length - 2) : s).replaceAll('.', ',');
    }

    if (v.abs() >= 1e9) return '${trim(v / 1e9)} млрд';
    if (v.abs() >= 1e6) return '${trim(v / 1e6)} млн';
    if (v.abs() >= 1e3) return '${trim(v / 1e3)} тыс';
    return v.toStringAsFixed(0);
  }

  FlTitlesData _titles(BuildContext context, String Function(int) bottom) {
    final small = Theme.of(context).textTheme.bodySmall;
    return FlTitlesData(
      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 58,
          getTitlesWidget: (v, meta) => Text(_compact(v), style: small),
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 28,
          interval: 1,
          getTitlesWidget: (v, meta) {
            if (v != v.roundToDouble()) return const SizedBox.shrink();
            final t = bottom(v.toInt());
            if (t.isEmpty) return const SizedBox.shrink();
            return Padding(padding: const EdgeInsets.only(top: 6), child: Text(t, style: small));
          },
        ),
      ),
    );
  }

  Widget _title(BuildContext context, String text, [String? hint]) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: Theme.of(context).textTheme.titleMedium),
            if (hint != null) Text(hint, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );

  Widget _lineChart(BuildContext context, List<PeriodPoint> months, List<double> values) {
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 240,
      child: Padding(
        padding: const EdgeInsets.only(right: 12, top: 8),
        child: LineChart(
          LineChartData(
            minY: 0,
            gridData: FlGridData(show: true, drawVerticalLine: false),
            borderData: FlBorderData(show: false),
            titlesData: _titles(context, (i) {
              if (i < 0 || i >= months.length) return '';
              return months[i].date.month == 1 ? '${months[i].date.year}' : '';
            }),
            lineBarsData: [
              LineChartBarData(
                spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i])],
                isCurved: false,
                barWidth: 2.5,
                color: color,
                dotData: FlDotData(show: false),
                belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.15)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final years = groupByYear(items);
    final months = groupByMonth(items);
    final color = Theme.of(context).colorScheme.primary;

    var running = 0.0;
    final cumulative = <double>[];
    for (final m in months) {
      running += m.total;
      cumulative.add(running);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Динамика')),
      body: items.isEmpty
          ? const Center(child: Text('Нет данных для графиков'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Выборка: ${items.length} записей',
                    style: Theme.of(context).textTheme.bodySmall),

                // ---- по годам ----
                _title(context, 'Вложения по годам'),
                SizedBox(
                  height: 240,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12, top: 8),
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        gridData: FlGridData(show: true, drawVerticalLine: false),
                        borderData: FlBorderData(show: false),
                        titlesData: _titles(context, (i) {
                          if (i < 0 || i >= years.length) return '';
                          return '${years[i].date.year}';
                        }),
                        barGroups: [
                          for (var i = 0; i < years.length; i++)
                            BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: years[i].total.toDouble(),
                                  width: 22,
                                  color: color,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < years.length; i++)
                  _YearRow(
                    year: years[i],
                    previous: i > 0 ? years[i - 1] : null,
                  ),

                // ---- по месяцам ----
                _title(context, 'Вложения по месяцам', 'Подписи на оси: январь каждого года'),
                if (months.length < 2)
                  const Text('Недостаточно данных для графика')
                else
                  _lineChart(
                    context,
                    months,
                    [for (final m in months) m.total.toDouble()],
                  ),

                // ---- накопительный итог ----
                _title(context, 'Накопленная сумма', 'Сколько всего вложено к каждому месяцу'),
                if (months.length < 2)
                  const Text('Недостаточно данных для графика')
                else
                  _lineChart(context, months, cumulative),
              ],
            ),
    );
  }
}

class _YearRow extends StatelessWidget {
  final PeriodPoint year;
  final PeriodPoint? previous;
  const _YearRow({required this.year, this.previous});

  @override
  Widget build(BuildContext context) {
    String change = '';
    Color? changeColor;
    if (previous != null && previous!.total > 0) {
      final pct = (year.total - previous!.total) / previous!.total * 100;
      change = '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%';
      changeColor = pct >= 0 ? Colors.green : Colors.red;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 52, child: Text('${year.date.year}')),
          Expanded(child: Text('${formatMoney(year.total)}  (${year.count} шт.)')),
          Text(change, style: TextStyle(color: changeColor)),
        ],
      ),
    );
  }
}
