import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/formatters/thousands_formatter.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_text_field.dart';

class EditCardScreen extends ConsumerStatefulWidget {
  const EditCardScreen({super.key, required this.card});
  final CardData card;

  @override
  ConsumerState<EditCardScreen> createState() => _EditCardScreenState();
}

class _EditCardScreenState extends ConsumerState<EditCardScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _limitCtrl;
  late String _currency;
  late int _closingDay;
  late int _paymentDay;
  late String _colorHex;
  bool _saving = false;

  static const _currencies = ['CLP', 'USD', 'EUR', 'ARS', 'MXN', 'BRL'];

  @override
  void initState() {
    super.initState();
    final c = widget.card;
    _nameCtrl = TextEditingController(text: c.name);
    _limitCtrl = TextEditingController(
      text: c.limitAmount != null
          ? ThousandsFormatter.format(c.limitAmount!.toStringAsFixed(0))
          : '',
    );
    _currency = c.currency;
    _closingDay = c.closingDay;
    _paymentDay = c.paymentDay;
    _colorHex = c.colorHex;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  double? get _limit => ThousandsFormatter.parse(_limitCtrl.text);

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(cardsRepositoryProvider);
      if (repo == null) return;
      final updated = widget.card.copyWith(
        name: _nameCtrl.text.trim(),
        currency: _currency,
        closingDay: _closingDay,
        paymentDay: _paymentDay,
        colorHex: _colorHex,
        limitAmount: Value(_limit),
      );
      await repo.updateCard(updated);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editar tarjeta')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            GpTextField(
              label: 'Nombre de la tarjeta',
              hint: 'Visa BCI',
              controller: _nameCtrl,
              maxLength: 22,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Ingresa un nombre' : null,
            ),
            const SizedBox(height: 16),
            _Section('Moneda'),
            Wrap(
              spacing: 8,
              children: _currencies.map((c) {
                final selected = c == _currency;
                return ChoiceChip(
                  label: Text(c),
                  selected: selected,
                  selectedColor: AppColors.accent,
                  labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                      fontWeight: selected ? FontWeight.w600 : null),
                  onSelected: (_) => setState(() => _currency = c),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            _Section('Cupo / Límite'),
            GpTextField(
              label: 'Cupo de la tarjeta (opcional)',
              hint: '0',
              controller: _limitCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsFormatter()],
              suffix: Text(_currency,
                  style: const TextStyle(
                      color: AppColors.textSecondaryLight, fontSize: 13)),
            ),
            const SizedBox(height: 4),
            const Text(
              'Si lo ingresas, verás el porcentaje de uso de tu tarjeta.',
              style: TextStyle(
                  color: AppColors.textSecondaryLight, fontSize: 12),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: _DayPicker(
                  label: 'Día de cierre',
                  value: _closingDay,
                  onChanged: (v) => setState(() => _closingDay = v),
                  infoTitle: '¿Qué es el día de cierre?',
                  infoBody:
                      'Es el día del mes en que termina tu período de compras.\n\n'
                      'Todo lo que compres ANTES de este día aparece en el '
                      'estado de cuenta actual.\n\n'
                      'Lo que compres DESPUÉS de este día se va al mes siguiente.',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DayPicker(
                  label: 'Día de pago',
                  value: _paymentDay,
                  onChanged: (v) => setState(() => _paymentDay = v),
                  infoTitle: '¿Qué es el día de pago?',
                  infoBody:
                      'Es el día del mes en que debes pagar el estado de cuenta '
                      'para evitar intereses.\n\n'
                      'También llamado "fecha límite de pago".',
                ),
              ),
            ]),
            const SizedBox(height: 16),
            _Section('Color de la tarjeta'),
            Wrap(
              spacing: 12,
              children: AppColors.cardColors.map((color) {
                int c(double v) => (v * 255.0).round().clamp(0, 255);
                final hex =
                    '#${c(color.r).toRadixString(16).padLeft(2, '0')}${c(color.g).toRadixString(16).padLeft(2, '0')}${c(color.b).toRadixString(16).padLeft(2, '0')}'.toUpperCase();
                final selected = hex == _colorHex;
                return GestureDetector(
                  onTap: () => setState(() => _colorHex = hex),
                  child: Container(
                    width: 40, height: 40,
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(
                              color: Theme.of(context).colorScheme.onSurface,
                              width: 3)
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            GpButton(
                label: 'Guardar cambios', onPressed: _save, loading: _saving),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: Theme.of(context).textTheme.labelMedium),
    );
  }
}

class _DayPicker extends StatelessWidget {
  const _DayPicker({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.infoTitle,
    required this.infoBody,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final String infoTitle;
  final String infoBody;

  void _showInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(infoTitle),
        content: Text(infoBody),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(width: 2),
            GestureDetector(
              onTap: () => _showInfo(context),
              child: const Icon(Icons.info_outline,
                  size: 15, color: AppColors.textSecondaryLight),
            ),
          ],
        ),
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
              value: value,
              isExpanded: true,
              items: List.generate(28, (i) => i + 1)
                  .map((d) => DropdownMenuItem(value: d, child: Text('$d')))
                  .toList(),
              onChanged: (v) => v != null ? onChanged(v) : null,
            ),
          ),
        ),
      ],
    );
  }
}
