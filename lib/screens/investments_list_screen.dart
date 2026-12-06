import 'package:flutter/material.dart';
import '../models/investment.dart';
import '../services/api_service.dart';
import '../utils/stats.dart';
import 'analytics_screen.dart';
import 'charts_screen.dart';
import 'investment_form_screen.dart';

enum SortField { id, investor, company, amount, date }

extension SortFieldLabel on SortField {
  String get label => switch (this) {
        SortField.id => 'Номер',
        SortField.investor => 'Инвестор',
        SortField.company => 'Компания',
        SortField.amount => 'Сумма',
        SortField.date => 'Дата',
      };
}

class InvestmentsListScreen extends StatefulWidget {
  const InvestmentsListScreen({super.key});

  @override
  State<InvestmentsListScreen> createState() => _InvestmentsListScreenState();
}

class _InvestmentsListScreenState extends State<InvestmentsListScreen> {
  final _api = ApiService();
  final _searchCtrl = TextEditingController();

  List<Investment> _items = [];
  bool _loading = true;
  String? _error;

  SortField _sortField = SortField.id;
  bool _ascending = true;
  int? _minAmount;
  int? _maxAmount;
  DateTime? _fromDate;
  DateTime? _toDate;

  bool get _filterActive =>
      _minAmount != null || _maxAmount != null || _fromDate != null || _toDate != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Список после поиска, фильтра по сумме и сортировки
  List<Investment> get _visible {
    final q = _searchCtrl.text.trim().toLowerCase();
    final list = _items.where((i) {
      if (q.isNotEmpty &&
          !i.investorName.toLowerCase().contains(q) &&
          !i.investedTo.toLowerCase().contains(q)) {
        return false;
      }
      if (_minAmount != null && i.investedMoney < _minAmount!) return false;
      if (_maxAmount != null && i.investedMoney > _maxAmount!) return false;
      if (_fromDate != null && i.investedDate.isBefore(_fromDate!)) return false;
      if (_toDate != null && i.investedDate.isAfter(_toDate!)) return false;
      return true;
    }).toList();

    int cmp(Investment a, Investment b) => switch (_sortField) {
          SortField.id => (a.id ?? 0).compareTo(b.id ?? 0),
          SortField.investor =>
            a.investorName.toLowerCase().compareTo(b.investorName.toLowerCase()),
          SortField.company =>
            a.investedTo.toLowerCase().compareTo(b.investedTo.toLowerCase()),
          SortField.amount => a.investedMoney.compareTo(b.investedMoney),
          SortField.date => a.investedDate.compareTo(b.investedDate),
        };

    list.sort((a, b) => _ascending ? cmp(a, b) : cmp(b, a));
    return list;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getAll();
      if (mounted) setState(() => _items = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm([Investment? item]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => InvestmentFormScreen(investment: item)),
    );
    if (changed == true) _load();
  }

  Future<bool> _confirmDelete(Investment item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить запись?'),
        content: Text('${item.investorName} → ${item.investedTo}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить')),
        ],
      ),
    );
    if (ok != true) return false;
    try {
      await _api.delete(item.id!);
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Не удалось удалить: $e')));
      }
      return false;
    }
  }

  Future<void> _openFilter() async {
    final minCtrl = TextEditingController(text: _minAmount?.toString() ?? '');
    final maxCtrl = TextEditingController(text: _maxAmount?.toString() ?? '');
    DateTime? from = _fromDate;
    DateTime? to = _toDate;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Future<void> pick(bool isFrom) async {
            final picked = await showDatePicker(
              context: ctx,
              initialDate: (isFrom ? from : to) ?? DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
            );
            if (picked != null) {
              setSheet(() {
                if (isFrom) {
                  from = picked;
                } else {
                  to = picked;
                }
              });
            }
          }

          Widget dateButton(String label, DateTime? value, bool isFrom) => Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => pick(isFrom),
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(value == null ? label : formatDate(value)),
                ),
              );

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Фильтры', style: Theme.of(ctx).textTheme.titleMedium),
                const SizedBox(height: 12),
                TextField(
                  controller: minCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Сумма от', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: maxCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Сумма до', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                Text('Период вложения', style: Theme.of(ctx).textTheme.bodySmall),
                const SizedBox(height: 6),
                Row(
                  children: [
                    dateButton('Дата от', from, true),
                    const SizedBox(width: 12),
                    dateButton('Дата до', to, false),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _minAmount = null;
                            _maxAmount = null;
                            _fromDate = null;
                            _toDate = null;
                          });
                          Navigator.pop(ctx);
                        },
                        child: const Text('Сбросить'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          setState(() {
                            _minAmount = int.tryParse(minCtrl.text.trim());
                            _maxAmount = int.tryParse(maxCtrl.text.trim());
                            _fromDate = from;
                            _toDate = to;
                          });
                          Navigator.pop(ctx);
                        },
                        child: const Text('Применить'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final total = visible.fold<int>(0, (s, i) => s + i.investedMoney);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Инвестиции'),
        actions: [
          IconButton(
            tooltip: 'Графики',
            icon: const Icon(Icons.show_chart),
            onPressed: visible.isEmpty
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ChartsScreen(items: visible)),
                    ),
          ),
          IconButton(
            tooltip: 'Аналитика',
            icon: const Icon(Icons.analytics_outlined),
            onPressed: visible.isEmpty
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AnalyticsScreen(items: visible)),
                    ),
          ),
          IconButton(tooltip: 'Обновить', onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: _loading && _items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: _load, child: const Text('Повторить')),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Поиск: инвестор или компания',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _searchCtrl.text.isEmpty
                                    ? null
                                    : IconButton(
                                        icon: const Icon(Icons.clear),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          setState(() {});
                                        },
                                      ),
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          PopupMenuButton<SortField>(
                            tooltip: 'Сортировка',
                            icon: const Icon(Icons.sort),
                            onSelected: (f) => setState(() {
                              if (_sortField == f) {
                                _ascending = !_ascending;
                              } else {
                                _sortField = f;
                                _ascending = true;
                              }
                            }),
                            itemBuilder: (_) => SortField.values
                                .map((f) => PopupMenuItem(
                                      value: f,
                                      child: Row(
                                        children: [
                                          Expanded(child: Text(f.label)),
                                          if (_sortField == f)
                                            Icon(
                                              _ascending
                                                  ? Icons.arrow_upward
                                                  : Icons.arrow_downward,
                                              size: 18,
                                            ),
                                        ],
                                      ),
                                    ))
                                .toList(),
                          ),
                          IconButton(
                            tooltip: 'Фильтр по сумме',
                            icon: Badge(
                              isLabelVisible: _filterActive,
                              child: const Icon(Icons.filter_alt_outlined),
                            ),
                            onPressed: _openFilter,
                          ),
                        ],
                      ),
                    ),
                    Card(
                      margin: const EdgeInsets.all(12),
                      child: ListTile(
                        title: const Text('Всего вложено'),
                        subtitle: Text(
                          'Записей: ${visible.length} из ${_items.length}  ·  '
                          '${_sortField.label} ${_ascending ? '↑' : '↓'}',
                        ),
                        trailing: Text(
                          formatMoney(total),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _load,
                        child: visible.isEmpty
                            ? ListView(
                                children: const [
                                  Padding(
                                    padding: EdgeInsets.all(32),
                                    child: Center(child: Text('Ничего не найдено')),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                itemCount: visible.length,
                                itemBuilder: (context, index) {
                                  final item = visible[index];
                                  return Dismissible(
                                    key: ValueKey(item.id),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      color: Colors.red,
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 20),
                                      child: const Icon(Icons.delete, color: Colors.white),
                                    ),
                                    confirmDismiss: (_) => _confirmDelete(item),
                                    onDismissed: (_) => setState(
                                      () => _items.removeWhere((e) => e.id == item.id),
                                    ),
                                    child: ListTile(
                                      leading: CircleAvatar(child: Text('${item.id}')),
                                      title: Text(item.investorName),
                                      subtitle: Text('${item.investedTo}  ·  ${formatDate(item.investedDate)}'),
                                      trailing: Text(formatMoney(item.investedMoney)),
                                      onTap: () => _openForm(item),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
    );
  }
}