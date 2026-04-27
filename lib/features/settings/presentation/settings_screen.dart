import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/providers/app_providers.dart';
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        children: [
          _SectionHeader('Apariencia'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Claro'),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined),
                  label: Text('Sistema'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Oscuro'),
                ),
              ],
              selected: {ref.watch(themeModeProvider)},
              onSelectionChanged: (s) =>
                  ref.read(themeModeProvider.notifier).setMode(s.first),
            ),
          ),
          const Divider(),
          _SectionHeader('Desarrollo'),
          ListTile(
            leading: const Icon(Icons.science_outlined),
            title: const Text('Cargar datos de prueba'),
            subtitle: const Text('4 tarjetas con escenarios variados'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _confirmSeedData(context, ref),
          ),
          const Divider(),
          _SectionHeader('Acerca de'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Personal GP'),
            subtitle: Text('v0.1.0 — Etapa 1'),
          ),
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Sin nube · Sin cuentas · Sin telemetría'),
            subtitle: Text('Tus datos solo en tu dispositivo'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSeedData(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cargar datos de prueba'),
        content: const Text(
            'Se agregarán 4 tarjetas con compras de ejemplo para explorar escenarios.\n\n'
            'No se eliminan datos existentes.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Cargar')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    await ref.read(demoDataServiceProvider)?.seed();

    if (context.mounted) {
      ref.invalidate(cardsStreamProvider);
      ref.invalidate(monthlyTotalsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Datos de prueba cargados')),
      );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(title,
          style: const TextStyle(
              color: AppColors.accent,
              fontWeight: FontWeight.w600,
              fontSize: 12)),
    );
  }
}
