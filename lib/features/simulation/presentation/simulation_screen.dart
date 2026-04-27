import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/formatters/thousands_formatter.dart';
import '../../../shared/extensions/currency_format.dart';
import '../../../shared/extensions/year_month.dart';
import '../../../shared/providers/app_providers.dart';

const _kInstallments = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 24, 36, 48];

class SimulationScreen extends ConsumerStatefulWidget {
  const SimulationScreen({super.key});

  @override
  ConsumerState<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends ConsumerState<SimulationScreen> {
  final _amountCtrl = TextEditingController();
  int _installments = 1;
  int? _selectedCardId;
  List<_MonthRow>? _result;
  bool _calculating = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  double get _amount => ThousandsFormatter.parse(_amountCtrl.text) ?? 0;
  double get _monthly => _amount / _installments;

  Future<void> _simulate(List<CardData> cards) async {
    final card = cards.firstWhere((c) => c.id == _selectedCardId);
    setState(() => _calculating = true);

    final repo = ref.read(purchasesRepositoryProvider);
    if (repo == null) { setState(() => _calculating = false); return; }

    final current = await repo.getMonthlyTotalsForCard(card.id);
    final start = YearMonth.now();
    final monthly = _monthly;

    final rows = <_MonthRow>[];
    for (var i = 0; i < _installments && i < 12; i++) {
      final ym = start.addMonths(i);
      final base = current[ym.toKey()] ?? 0;
      rows.add(_MonthRow(yearMonth: ym, current: base, delta: monthly));
    }

    setState(() { _result = rows; _calculating = false; });
  }

  void _reset() => setState(() {
    _amountCtrl.clear();
    _installments = 1;
    _result = null;
  });

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(cardsStreamProvider).valueOrNull ?? [];
    _selectedCardId ??= cards.firstWhere(
          (c) => c.isDefault,
          orElse: () => cards.isNotEmpty ? cards.first : cards.first,
        ).id;

    final selectedCard = cards.isEmpty
        ? null
        : cards.firstWhere((c) => c.id == _selectedCardId,
            orElse: () => cards.first);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulación'),
        actions: [
          if (_result != null)
            TextButton(onPressed: _reset, child: const Text('Limpiar')),
        ],
      ),
      body: cards.isEmpty
          ? const Center(
              child: Text('Agrega una tarjeta primero',
                  style: TextStyle(color: AppColors.textSecondaryLight)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _FormCard(
                  amountCtrl: _amountCtrl,
                  installments: _installments,
                  selectedCardId: _selectedCardId,
                  cards: cards,
                  amount: _amount,
                  monthly: _monthly,
                  currency: selectedCard?.currency ?? 'CLP',
                  calculating: _calculating,
                  onInstallmentsChanged: (v) =>
                      setState(() { _installments = v; _result = null; }),
                  onCardChanged: (id) =>
                      setState(() { _selectedCardId = id; _result = null; }),
                  onAmountChanged: () => setState(() { _result = null; }),
                  onSimulate: () => _simulate(cards),
                ),
                if (_result != null && selectedCard != null) ...[
                  const SizedBox(height: 24),
                  _ImpactTable(
                    rows: _result!,
                    currency: selectedCard.currency,
                    cardName: selectedCard.name,
                  ),
                  const SizedBox(height: 24),
                  _CardsFitSection(
                    monthlyInstallment: _monthly,
                    selectedCardId: selectedCard.id,
                  ),
                ],
                const SizedBox(height: 40),
              ],
            ),
    );
  }
}

// ── Form ────────────────────────────────────────────────────────────────────

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.amountCtrl,
    required this.installments,
    required this.selectedCardId,
    required this.cards,
    required this.amount,
    required this.monthly,
    required this.currency,
    required this.calculating,
    required this.onInstallmentsChanged,
    required this.onCardChanged,
    required this.onAmountChanged,
    required this.onSimulate,
  });

  final TextEditingController amountCtrl;
  final int installments;
  final int? selectedCardId;
  final List<CardData> cards;
  final double amount;
  final double monthly;
  final String currency;
  final bool calculating;
  final ValueChanged<int> onInstallmentsChanged;
  final ValueChanged<int> onCardChanged;
  final VoidCallback onAmountChanged;
  final VoidCallback onSimulate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Qué pasa si compro esto?',
                style: Theme.of(context).textTheme.titleMedium),
            Text('Calcula sin guardar nada',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.textSecondaryLight)),
            const SizedBox(height: 16),
            TextFormField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsFormatter()],
              onChanged: (_) => onAmountChanged(),
              decoration: const InputDecoration(labelText: 'Monto total'),
            ),
            const SizedBox(height: 14),
            Text('Cuotas', style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            _GpDropdown<int>(
              value: installments,
              items: _kInstallments,
              label: (n) => n == 1 ? '1 cuota (contado)' : '$n cuotas',
              onChanged: onInstallmentsChanged,
            ),
            const SizedBox(height: 14),
            Text('Tarjeta', style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            _GpDropdown<int>(
              value: selectedCardId,
              items: cards.map((c) => c.id).toList(),
              label: (id) {
                final c = cards.firstWhere((c) => c.id == id);
                return c.name;
              },
              onChanged: onCardChanged,
            ),
            if (amount > 0) ...[
              const SizedBox(height: 12),
              Text(
                '${monthly.formatAs(currency)} / mes × $installments',
                style: const TextStyle(
                    color: AppColors.accent, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                    amount > 0 && selectedCardId != null && !calculating
                        ? onSimulate
                        : null,
                icon: calculating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.play_arrow_rounded),
                label: const Text('Ver impacto'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Impact table ─────────────────────────────────────────────────────────────

class _MonthRow {
  const _MonthRow(
      {required this.yearMonth, required this.current, required this.delta});
  final YearMonth yearMonth;
  final double current;
  final double delta;
  double get withPurchase => current + delta;
}

class _ImpactTable extends StatelessWidget {
  const _ImpactTable({
    required this.rows,
    required this.currency,
    required this.cardName,
  });
  final List<_MonthRow> rows;
  final String currency;
  final String cardName;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context)
        .textTheme
        .labelSmall
        ?.copyWith(color: AppColors.textSecondaryLight);
    final total = rows.fold(0.0, (s, r) => s + r.delta);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Impacto en $cardName',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(flex: 2, child: Text('Mes', style: labelStyle)),
          Expanded(flex: 3, child: Text('Actual', style: labelStyle, textAlign: TextAlign.right)),
          Expanded(flex: 3, child: Text('Con compra', style: labelStyle, textAlign: TextAlign.right)),
          Expanded(flex: 3, child: Text('Diferencia', style: labelStyle?.copyWith(color: AppColors.warning), textAlign: TextAlign.right)),
        ]),
        const SizedBox(height: 4),
        const Divider(height: 1),
        ...rows.map((r) => _TableRow(row: r, currency: currency)),
        const Divider(height: 1),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
                flex: 8,
                child: Text('Total adicional',
                    style: Theme.of(context).textTheme.labelMedium)),
            Expanded(
              flex: 3,
              child: Text(
                total.formatAs(currency),
                textAlign: TextAlign.right,
                style: const TextStyle(
                    color: AppColors.warning,
                    fontWeight: FontWeight.bold,
                    fontSize: 13),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.row, required this.currency});
  final _MonthRow row;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
              flex: 2,
              child: Text(row.yearMonth.toDisplay(),
                  style: Theme.of(context).textTheme.bodyMedium)),
          Expanded(
              flex: 3,
              child: Text(row.current.formatAs(currency),
                  textAlign: TextAlign.right,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.textSecondaryLight))),
          Expanded(
              flex: 3,
              child: Text(row.withPurchase.formatAs(currency),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13))),
          Expanded(
              flex: 3,
              child: Text('+${row.delta.formatAs(currency)}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      color: AppColors.warning, fontSize: 12))),
        ],
      ),
    );
  }
}

// ── Cards fit section ────────────────────────────────────────────────────────

class _CardsFitSection extends ConsumerWidget {
  const _CardsFitSection(
      {required this.monthlyInstallment, required this.selectedCardId});
  final double monthlyInstallment;
  final int selectedCardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardsStreamProvider).valueOrNull ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('¿En qué tarjeta cabe?',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        ...cards.map((card) => _CardFitTile(
              card: card,
              monthlyInstallment: monthlyInstallment,
              isSelected: card.id == selectedCardId,
            )),
      ],
    );
  }
}

class _CardFitTile extends ConsumerWidget {
  const _CardFitTile({
    required this.card,
    required this.monthlyInstallment,
    required this.isSelected,
  });
  final CardData card;
  final double monthlyInstallment;
  final bool isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(monthlyTotalsForCardProvider(card.id));
    final debt = totals.valueOrNull?[YearMonth.now().toKey()] ?? 0.0;
    final limit = card.limitAmount;
    final hasLimit = limit != null && limit > 0;
    final available = hasLimit ? (limit - debt).clamp(0.0, limit) : null;
    final fits = available == null ? null : available >= monthlyInstallment;
    final cardColor = Color(int.parse(card.colorHex.replaceFirst('#', '0xFF')));

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isSelected
            ? Theme.of(context).colorScheme.surfaceContainerHighest
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: isSelected
            ? Border.all(color: AppColors.accent.withAlpha(120), width: 1.5)
            : Border.all(
                color: Theme.of(context).colorScheme.outline.withAlpha(60)),
      ),
      child: Row(
        children: [
          Container(
            width: 10, height: 10,
            decoration: BoxDecoration(color: cardColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(card.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: isSelected ? FontWeight.w600 : null)),
                Text(
                  available != null
                      ? 'Disponible ${available.formatAs(card.currency)}'
                      : 'Sin cupo registrado',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondaryLight),
                ),
              ],
            ),
          ),
          if (fits == true)
            const Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 22)
          else if (fits == false)
            const Icon(Icons.cancel_rounded,
                color: AppColors.danger, size: 22)
          else
            const Icon(Icons.help_outline_rounded,
                color: AppColors.textSecondaryLight, size: 22),
        ],
      ),
    );
  }
}

// ── Generic dropdown ──────────────────────────────────────────────────────────

class _GpDropdown<T> extends StatelessWidget {
  const _GpDropdown({
    required this.value,
    required this.items,
    required this.label,
    required this.onChanged,
  });
  final T? value;
  final List<T> items;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonHideUnderline(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          color: Theme.of(context).inputDecorationTheme.fillColor,
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(12),
        ),
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items
              .map((item) => DropdownMenuItem<T>(
                    value: item,
                    child: Text(label(item),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ))
              .toList(),
          onChanged: (v) => v != null ? onChanged(v) : null,
        ),
      ),
    );
  }
}
