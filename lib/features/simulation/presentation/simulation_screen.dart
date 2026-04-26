import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/formatters/thousands_formatter.dart';
import '../../../shared/extensions/currency_format.dart';
import '../../../shared/extensions/year_month.dart';
import '../../../shared/providers/app_providers.dart';
import '../../dashboard/presentation/widgets/monthly_chart.dart';

const _kInstallments = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 24, 36, 48];

class SimulationScreen extends ConsumerStatefulWidget {
  const SimulationScreen({super.key});

  @override
  ConsumerState<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends ConsumerState<SimulationScreen> {
  final _amountCtrl = TextEditingController();
  int _installments = 1;
  Map<String, double>? _currentTotals;
  Map<String, double>? _simulatedTotals;
  bool _calculating = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  double get _amount => ThousandsFormatter.parse(_amountCtrl.text) ?? 0;

  void _simulate() async {
    if (_amount <= 0) return;
    setState(() => _calculating = true);

    final repo = ref.read(purchasesRepositoryProvider);
    if (repo == null) { setState(() => _calculating = false); return; }

    final current = await repo.getMonthlyTotals();
    final startYM = YearMonth.now();
    final monthlyAmt = _amount / _installments;

    final simulated = Map<String, double>.from(current);
    for (var i = 0; i < _installments && i < 12; i++) {
      final key = startYM.addMonths(i).toKey();
      simulated[key] = (simulated[key] ?? 0) + monthlyAmt;
    }

    setState(() {
      _currentTotals = current;
      _simulatedTotals = simulated;
      _calculating = false;
    });
  }

  void _reset() {
    setState(() {
      _amountCtrl.clear();
      _installments = 1;
      _currentTotals = null;
      _simulatedTotals = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cardsAsync = ref.watch(cardsStreamProvider);
    final primaryCurrency = cardsAsync.valueOrNull?.isNotEmpty == true
        ? cardsAsync.valueOrNull!.first.currency
        : 'CLP';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulación'),
        actions: [
          if (_simulatedTotals != null)
            TextButton(onPressed: _reset, child: const Text('Limpiar')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('¿Qué pasa si compro esto?',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('Calcula sin guardar nada',
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsFormatter()],
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Monto total',
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Cuotas',
                      style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: 6),
                  DropdownButtonHideUnderline(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .inputDecorationTheme
                            .fillColor,
                        border: Border.all(
                            color: Theme.of(context).colorScheme.outline),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButton<int>(
                        value: _installments,
                        isExpanded: true,
                        items: _kInstallments
                            .map((n) => DropdownMenuItem(
                                  value: n,
                                  child: Text(n == 1
                                      ? '1 cuota (contado)'
                                      : '$n cuotas'),
                                ))
                            .toList(),
                        onChanged: (v) => v != null
                            ? setState(() => _installments = v)
                            : null,
                      ),
                    ),
                  ),
                  if (_amount > 0)
                    Text(
                      '${(_amount / _installments).formatAs(primaryCurrency)} / mes',
                      style: const TextStyle(
                          color: AppColors.accent, fontWeight: FontWeight.w600),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _amount > 0 && !_calculating ? _simulate : null,
                      icon: _calculating
                          ? const SizedBox(
                              width: 16, height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.play_arrow),
                      label: const Text('Ver impacto'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_simulatedTotals != null && _currentTotals != null) ...[
            const SizedBox(height: 24),
            Text('Deuda actual', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SizedBox(
              height: 160,
              child: MonthlyChart(data: _currentTotals!, currency: primaryCurrency),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: Text('Con esta compra',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.warning.withAlpha(40),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '+${(_amount / _installments).formatAs(primaryCurrency)}/mes',
                  style: const TextStyle(
                      color: AppColors.warning, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: 160,
              child: MonthlyChart(data: _simulatedTotals!, currency: primaryCurrency),
            ),
            const SizedBox(height: 16),
            _ImpactSummary(
              current: _currentTotals!,
              simulated: _simulatedTotals!,
              currency: primaryCurrency,
              installments: _installments,
            ),
          ],
        ],
      ),
    );
  }
}

class _ImpactSummary extends StatelessWidget {
  const _ImpactSummary({
    required this.current,
    required this.simulated,
    required this.currency,
    required this.installments,
  });
  final Map<String, double> current;
  final Map<String, double> simulated;
  final String currency;
  final int installments;

  @override
  Widget build(BuildContext context) {
    final now = YearMonth.now().toKey();
    final currentNow = current[now] ?? 0;
    final simulatedNow = simulated[now] ?? 0;
    final delta = simulatedNow - currentNow;
    final peakKey = simulated.entries.reduce((a, b) => a.value > b.value ? a : b).key;
    final peakYM = YearMonth.parse(peakKey);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resumen del impacto',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            _Row('Incremento mensual', '+${delta.formatAs(currency)}',
                color: AppColors.warning),
            _Row('Mes de mayor deuda', peakYM.toDisplay()),
            _Row('Duración', '$installments ${installments == 1 ? "mes" : "meses"}'),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: color ?? Theme.of(context).colorScheme.onSurface)),
        ],
      ),
    );
  }
}
