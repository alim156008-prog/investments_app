import 'package:flutter/material.dart';
import '../models/investment.dart';
import '../utils/stats.dart';

class AnalyticsScreen extends StatefulWidget {
  final List<Investment> items;
  const AnalyticsScreen({super.key, required this.items});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late final InvestmentStats _s = InvestmentStats.from(widget.items);
  bool _byCompany = true;

  Widget _metric(String label, String value) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: Theme.of(context).textTheme.titleMedium),
              ),
            ],
          ),
        ),
      );

  Widget _grid(List<Widget> children) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.2,
        children: children,
      );

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s.count == 0) {
      return Scaffold(
        appBar: AppBar(title: const Text('Аналитика')),
        body: const Center(child: Text('Нет данных для анализа')),
      );
    }

    final groups = _byCompany ? s.byCompany : s.byInvestor;
    final maxTotal = groups.isEmpty ? 1 : groups.first.total;

    final insights = <String>[
      'На 3 крупнейшие компании приходится ${(s.top3CompaniesShare * 100).toStringAsFixed(1)}% всех вложений.',
      if (s.median > 0 && s.average > s.median * 1.2)
        'Среднее заметно выше медианы: несколько крупных вложений тянут среднее вверх.',
      if (s.outliers > 0)
        'Нетипично крупных или мелких вложений (выбросов): ${s.outliers}.',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Аналитика')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Выборка: ${s.count} записей', style: Theme.of(context).textTheme.bodySmall),
          _title('Основные показатели'),
          _grid([
            _metric('Всего вложено', formatMoney(s.total)),
            _metric('Количество', '${s.count}'),
            _metric('Среднее вложение', formatMoney(s.average)),
            _metric('Медиана', formatMoney(s.median)),
          ]),
          _title('Разброс значений'),
          _grid([
            _metric('Минимум', formatMoney(s.min)),
            _metric('Максимум', formatMoney(s.max)),
            _metric('Стандартное отклонение', formatMoney(s.stdDev)),
            _metric('Выбросы', '${s.outliers}'),
            _metric('Квартиль Q1 (25%)', formatMoney(s.q1)),
            _metric('Квартиль Q3 (75%)', formatMoney(s.q3)),
          ]),
          _title('Выводы'),
          ...insights.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  '),
                    Expanded(child: Text(t)),
                  ],
                ),
              )),
          _title('Распределение вложений'),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Компании')),
              ButtonSegment(value: false, label: Text('Инвесторы')),
            ],
            selected: {_byCompany},
            onSelectionChanged: (v) => setState(() => _byCompany = v.first),
          ),
          const SizedBox(height: 12),
          ...groups.take(8).map((g) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${g.name} (${g.count})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text('${formatMoney(g.total)}  ·  ${(g.share * 100).toStringAsFixed(1)}%'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: g.total / maxTotal,
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              )),
          if (groups.length > 8)
            Text('Показаны 8 крупнейших из ${groups.length}',
                style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
