import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/formatters/thousands_formatter.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_text_field.dart';

class AddCardScreen extends ConsumerStatefulWidget {
  const AddCardScreen({super.key});

  @override
  ConsumerState<AddCardScreen> createState() => _AddCardScreenState();
}

class _AddCardScreenState extends ConsumerState<AddCardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _limitCtrl = TextEditingController();
  String _currency = 'CLP';
  int _closingDay = 1;
  int _paymentDay = 10;
  String _colorHex = '#3B82F6';
  bool _saving = false;

  static const _currencies = ['CLP', 'USD', 'EUR', 'ARS', 'MXN', 'BRL'];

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
      await repo.addCard(
        name: _nameCtrl.text.trim(),
        currency: _currency,
        closingDay: _closingDay,
        paymentDay: _paymentDay,
        colorHex: _colorHex,
        limitAmount: _limit,
      );
      if (mounted) Navigator.pop(context);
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
      appBar: AppBar(title: const Text('Nueva tarjeta')),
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
                      'Lo que compres DESPUÉS de este día se va al mes siguiente.\n\n'
                      'Ejemplo: si tu cierre es el día 15 y compras el día 16, '
                      'ese gasto se cobra el próximo mes.',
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
                      'También llamado "fecha límite de pago".\n\n'
                      'Suele ser entre 10 y 20 días después del cierre.\n\n'
                      'Ejemplo: si tu cierre es el 15 y tu pago el 5 del mes '
                      'siguiente, tienes 20 días para pagar.',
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
                label: 'Guardar tarjeta', onPressed: _save, loading: _saving),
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
              border:
                  Border.all(color: Theme.of(context).colorScheme.outline),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButton<int>(
              value: value,
              isExpanded: true,
              items: List.generate(28, (i) => i + 1)
                  .map((d) =>
                      DropdownMenuItem(value: d, child: Text('$d')))
                  .toList(),
              onChanged: (v) => v != null ? onChanged(v) : null,
            ),
          ),
        ),
      ],
    );
  }
}
