import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/extensions/currency_format.dart';
import '../../../shared/extensions/year_month.dart';
import '../../../shared/formatters/thousands_formatter.dart';
import '../../../shared/providers/app_providers.dart';
import '../../cards/presentation/card_detail_screen.dart';
import '../../cards/presentation/widgets/card_banner.dart';
import 'widgets/month_cards_widget.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardsAsync = ref.watch(cardsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Personal GP')),
      body: cardsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (cards) {
          if (cards.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.credit_card_off_outlined,
                      size: 64, color: AppColors.textSecondaryLight),
                  const SizedBox(height: 16),
                  Text('No hay tarjetas',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                    'Ve a la sección Tarjetas para agregar la primera',
                    style:
                        TextStyle(color: AppColors.textSecondaryLight),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }
          final defaultCard = ref.watch(defaultCardProvider)!;
          return _CardView(card: defaultCard);
        },
      ),
    );
  }
}

class _CardView extends ConsumerWidget {
  const _CardView({required this.card});
  final CardData card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color =
        Color(int.parse(card.colorHex.replaceFirst('#', '0xFF')));
    final totalsAsync = ref.watch(monthlyTotalsForCardProvider(card.id));
    final currentMonthTotal =
        totalsAsync.valueOrNull?[YearMonth.now().toKey()] ?? 0.0;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(monthlyTotalsForCardProvider(card.id));
        ref.invalidate(cardsStreamProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => CardDetailScreen(card: card)),
            ).then((_) => ref.invalidate(cardsStreamProvider)),
            child: CardBanner(
              card: card,
              color: color,
              currentMonthTotal: currentMonthTotal,
            ),
          ),
          const SizedBox(height: 20),
          _SummaryRow(
            currentTotal: currentMonthTotal,
            currency: card.currency,
            month: YearMonth.now().toDisplay(),
          ),
          const SizedBox(height: 12),
          _PaymentStatus(card: card, totalDebt: currentMonthTotal),
          const SizedBox(height: 20),
          Text('Deuda proyectada',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          totalsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (data) => MonthCardsWidget(
              data: data,
              currency: card.currency,
              cardId: card.id,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.currentTotal,
    required this.currency,
    required this.month,
  });

  final double currentTotal;
  final String currency;
  final String month;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Gasto este mes',
                  style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 2),
              Text(
                currentTotal.formatAs(currency),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
        Text(month,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.textSecondaryLight)),
      ],
    );
  }
}

// ── Payment status ────────────────────────────────────────────────────────────

class _PaymentStatus extends ConsumerWidget {
  const _PaymentStatus({required this.card, required this.totalDebt});
  final CardData card;
  final double totalDebt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yearMonth = YearMonth.now().toKey();
    final paymentAsync = ref.watch(
      monthlyPaymentProvider((cardId: card.id, yearMonth: yearMonth)),
    );
    final paid = paymentAsync.valueOrNull?.amountPaid ?? 0.0;
    final pending = (totalDebt - paid).clamp(0.0, double.infinity);
    final hasPaid = paid > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasPaid) ...[
                  _StatusLine('Pagado', paid.formatAs(card.currency),
                      AppColors.success),
                  const SizedBox(height: 2),
                  _StatusLine(
                    pending > 0 ? 'Pendiente' : 'Al día',
                    pending > 0
                        ? pending.formatAs(card.currency)
                        : '✓',
                    pending > 0 ? AppColors.warning : AppColors.success,
                  ),
                ] else
                  Text(
                    'Sin pago registrado este mes',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondaryLight),
                  ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () =>
                _showPaymentSheet(context, ref, yearMonth, paid),
            icon: Icon(
              hasPaid ? Icons.edit_outlined : Icons.payments_outlined,
              size: 18,
            ),
            label: Text(hasPaid ? 'Editar' : 'Registrar pago'),
          ),
        ],
      ),
    );
  }

  void _showPaymentSheet(
    BuildContext context,
    WidgetRef ref,
    String yearMonth,
    double currentPaid,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PaymentSheet(
        card: card,
        yearMonth: yearMonth,
        totalDebt: totalDebt,
        currentPaid: currentPaid,
        onSaved: () => ref.invalidate(monthlyPaymentProvider),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('$label  ',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondaryLight)),
        Text(value,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: color, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

// ── Payment bottom sheet ──────────────────────────────────────────────────────

class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({
    required this.card,
    required this.yearMonth,
    required this.totalDebt,
    required this.currentPaid,
    required this.onSaved,
  });
  final CardData card;
  final String yearMonth;
  final double totalDebt;
  final double currentPaid;
  final VoidCallback onSaved;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  late final TextEditingController _ctrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.currentPaid > 0
          ? ThousandsFormatter.format(
              widget.currentPaid.toStringAsFixed(0))
          : '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double get _amount => ThousandsFormatter.parse(_ctrl.text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final pending = (widget.totalDebt - _amount).clamp(0.0, double.infinity);

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Registrar pago — ${YearMonth.parse(widget.yearMonth).toDisplay()}',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Deuda total: ${widget.totalDebt.formatAs(widget.card.currency)}',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.textSecondaryLight),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsFormatter()],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Monto pagado',
              suffixText: widget.card.currency,
            ),
          ),
          if (_ctrl.text.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pendiente',
                    style: Theme.of(context).textTheme.bodySmall),
                Text(
                  pending > 0
                      ? pending.formatAs(widget.card.currency)
                      : 'Pagado en su totalidad',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: pending > 0
                        ? AppColors.warning
                        : AppColors.success,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _amount > 0 && !_saving ? () => _savePayment(context) : null,
                child: _saving
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Guardar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _savePayment(BuildContext context) async {
    setState(() => _saving = true);
    try {
      final container = ProviderScope.containerOf(context);
      final repo = container.read(paymentsRepositoryProvider);
      await repo?.upsertPayment(widget.card.id, widget.yearMonth, _amount);
      widget.onSaved();
      if (context.mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
