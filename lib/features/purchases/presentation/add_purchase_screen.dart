import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../shared/extensions/currency_format.dart';
import '../../../shared/formatters/thousands_formatter.dart';
import '../../../shared/extensions/year_month.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_text_field.dart';

const _kInstallments = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 24, 36, 48];

class AddPurchaseScreen extends ConsumerStatefulWidget {
  const AddPurchaseScreen({super.key, this.preselectedCard});
  final CardData? preselectedCard;

  @override
  ConsumerState<AddPurchaseScreen> createState() => _AddPurchaseScreenState();
}

class _AddPurchaseScreenState extends ConsumerState<AddPurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  int _installments = 1;
  CardData? _selectedCard;
  YearMonth _startYM = YearMonth.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedCard = widget.preselectedCard;
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  double get _amount => ThousandsFormatter.parse(_amountCtrl.text) ?? 0;
  double get _monthlyAmount => _installments > 0 ? _amount / _installments : 0;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCard == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecciona una tarjeta')));
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = ref.read(purchasesRepositoryProvider);
      if (repo == null) return;
      await repo.addPurchase(
        cardId: _selectedCard!.id,
        description: _descCtrl.text.trim(),
        totalAmount: _amount,
        installmentCount: _installments,
        startYearMonth: _startYM.toKey(),
      );
      if (mounted) {
        ref.invalidate(monthlyTotalsProvider);
        ref.invalidate(monthlyTotalsForCardProvider);
        ref.invalidate(monthBreakdownProvider);
        Navigator.pop(context);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickStartMonth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_startYM.year, _startYM.month),
      firstDate: DateTime(now.year, now.month - 1),
      lastDate: DateTime(now.year + 2),
      helpText: 'Primera cuota',
    );
    if (picked != null && mounted) {
      setState(() => _startYM = YearMonth(picked.year, picked.month));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cardsAsync = ref.watch(cardsStreamProvider);
    final currency = _selectedCard?.currency ?? 'CLP';

    return Scaffold(
      appBar: AppBar(title: const Text('Nueva compra')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            cardsAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
              data: (cards) => DropdownButtonFormField<CardData>(
                // ignore: deprecated_member_use
                value: _selectedCard,
                decoration: const InputDecoration(labelText: 'Tarjeta'),
                items: cards.map((c) => DropdownMenuItem(
                      value: c,
                      child: Row(children: [
                        Container(
                          width: 12, height: 12,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: Color(int.parse(c.colorHex.replaceFirst('#', '0xFF'))),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(c.name),
                      ]),
                    )).toList(),
                onChanged: (v) => setState(() => _selectedCard = v),
                validator: (_) => _selectedCard == null ? 'Selecciona una tarjeta' : null,
              ),
            ),
            const SizedBox(height: 16),
            GpTextField(
              label: 'Descripción',
              hint: 'Notebook, Celular...',
              controller: _descCtrl,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa una descripción' : null,
            ),
            const SizedBox(height: 16),
            GpTextField(
              label: 'Monto total',
              hint: '0',
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsFormatter()],
              onChanged: (_) => setState(() {}),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Ingresa el monto';
                if ((double.tryParse(v.replaceAll(',', '.')) ?? 0) <= 0) {
                  return 'El monto debe ser mayor a 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Text('Cuotas',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            DropdownButtonHideUnderline(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: Theme.of(context).inputDecorationTheme.fillColor,
                  border: Border.all(color: Theme.of(context).colorScheme.outline),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButton<int>(
                  value: _installments,
                  isExpanded: true,
                  items: _kInstallments
                      .map((n) => DropdownMenuItem(
                            value: n,
                            child: Text(n == 1 ? '1 cuota (contado)' : '$n cuotas'),
                          ))
                      .toList(),
                  onChanged: (v) => v != null ? setState(() => _installments = v) : null,
                ),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Primera cuota'),
              subtitle: Text(_startYM.toDisplay()),
              trailing: const Icon(Icons.calendar_month_outlined),
              onTap: _pickStartMonth,
            ),
            const Divider(height: 32),
            if (_amount > 0) ...[
              _PreviewRow('Monto por cuota',
                  _monthlyAmount.formatAs(currency)),
              _PreviewRow('Total',
                  _amount.formatAs(currency)),
              _PreviewRow('Última cuota',
                  _startYM.addMonths(_installments - 1).toDisplay()),
              const SizedBox(height: 16),
            ],
            GpButton(label: 'Confirmar compra', onPressed: _save, loading: _saving),
          ],
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
