import 'package:flutter/material.dart';
import '../models/investment.dart';
import '../services/api_service.dart';
import '../utils/stats.dart';

class InvestmentFormScreen extends StatefulWidget {
  final Investment? investment; // null = добавление, иначе редактирование
  const InvestmentFormScreen({super.key, this.investment});

  @override
  State<InvestmentFormScreen> createState() => _InvestmentFormScreenState();
}

class _InvestmentFormScreenState extends State<InvestmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _api = ApiService();
  late final TextEditingController _name;
  late final TextEditingController _money;
  late final TextEditingController _to;
  late DateTime _date;
  bool _saving = false;

  bool get _isEdit => widget.investment != null;

  @override
  void initState() {
    super.initState();
    final i = widget.investment;
    _name = TextEditingController(text: i?.investorName ?? '');
    _money = TextEditingController(text: i?.investedMoney.toString() ?? '');
    _to = TextEditingController(text: i?.investedTo ?? '');
    final now = DateTime.now();
    _date = i?.investedDate ?? DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _name.dispose();
    _money.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final item = Investment(
      id: widget.investment?.id,
      investorName: _name.text.trim(),
      investedMoney: int.parse(_money.text.trim()),
      investedTo: _to.text.trim(),
      investedDate: _date,
    );
    try {
      _isEdit ? await _api.update(item) : await _api.create(item);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
      }
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Обязательное поле' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Редактирование' : 'Новая запись')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _name,
                maxLength: 50,
                decoration: const InputDecoration(labelText: 'Инвестор', border: OutlineInputBorder()),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _money,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Сумма', border: OutlineInputBorder()),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n < 0) return 'Введите целое число';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _to,
                maxLength: 50,
                decoration: const InputDecoration(labelText: 'Во что вложено', border: OutlineInputBorder()),
                validator: _required,
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Дата вложения',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(formatDate(_date)),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Сохранить'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}