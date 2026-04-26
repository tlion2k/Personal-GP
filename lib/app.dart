import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/lock_screen.dart';
import 'features/cards/presentation/add_card_screen.dart';
import 'features/cards/presentation/cards_screen.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/purchases/presentation/add_purchase_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/simulation/presentation/simulation_screen.dart';
import 'shared/providers/app_providers.dart';

class PersonalGP extends ConsumerWidget {
  const PersonalGP({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(dbProvider);
    return MaterialApp(
      title: 'Personal GP',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      home: db == null ? const LockScreen() : const _MainShell(),
    );
  }
}

class _MainShell extends ConsumerStatefulWidget {
  const _MainShell();

  @override
  ConsumerState<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<_MainShell> {
  int _index = 0;

  static const _screens = [
    DashboardScreen(),
    CardsScreen(),
    SimulationScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final hasCards =
        ref.watch(cardsStreamProvider).valueOrNull?.isNotEmpty ?? false;
    final defaultCard = ref.watch(defaultCardProvider);

    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.credit_card_outlined),
            selectedIcon: Icon(Icons.credit_card),
            label: 'Tarjetas',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'Simulación',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Ajustes',
          ),
        ],
      ),
      floatingActionButton: _buildFab(context, hasCards, defaultCard),
    );
  }

  Widget? _buildFab(BuildContext context, bool hasCards, cardData) {
    switch (_index) {
      case 0:
        if (!hasCards) return null;
        return FloatingActionButton.extended(
          heroTag: 'fab_purchase',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddPurchaseScreen(preselectedCard: cardData),
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Nueva compra'),
        );
      case 1:
        return FloatingActionButton.extended(
          heroTag: 'fab_card',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCardScreen()),
          ),
          icon: const Icon(Icons.add_card),
          label: const Text('Agregar tarjeta'),
        );
      default:
        return null;
    }
  }
}
