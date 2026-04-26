import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/extensions/currency_format.dart';
import '../../../shared/extensions/year_month.dart';
import '../../../shared/providers/app_providers.dart';
import '../../dashboard/presentation/widgets/month_cards_widget.dart';
import '../../purchases/presentation/add_purchase_screen.dart';
import 'edit_card_screen.dart';
import 'widgets/card_banner.dart';

class CardDetailScreen extends ConsumerWidget {
  const CardDetailScreen({super.key, required this.card});
  final CardData card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = Color(int.parse(card.colorHex.replaceFirst('#', '0xFF')));
    final purchasesAsync = ref.watch(purchasesStreamProvider(card.id));
    final totalsAsync = ref.watch(monthlyTotalsForCardProvider(card.id));
    final defaultCardId = ref.watch(defaultCardIdProvider);
    final isDefault = card.id == (defaultCardId ?? -1) ||
        (defaultCardId == null &&
            (ref.watch(cardsStreamProvider).valueOrNull?.firstOrNull?.id ==
                card.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(card.name),
        actions: [
          IconButton(
            tooltip: isDefault ? 'Tarjeta principal' : 'Establecer como principal',
            icon: Icon(
              isDefault ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isDefault ? AppColors.accent : null,
            ),
            onPressed: isDefault
                ? null
                : () => ref
                    .read(defaultCardIdProvider.notifier)
                    .setDefault(card.id),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => EditCardScreen(card: card),
                ),
              );
              if (updated == true) {
                ref.invalidate(monthlyTotalsForCardProvider(card.id));
                ref.invalidate(cardsStreamProvider);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AddPurchaseScreen(preselectedCard: card),
          ),
        ).then((_) {
          ref.invalidate(monthlyTotalsForCardProvider(card.id));
          ref.invalidate(monthlyTotalsProvider);
        }),
        icon: const Icon(Icons.add),
        label: const Text('Nueva compra'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CardBanner(
            card: card,
            color: color,
            currentMonthTotal:
                totalsAsync.valueOrNull?[YearMonth.now().toKey()] ?? 0.0,
          ),
          const SizedBox(height: 20),
          Text('Deuda por mes',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          totalsAsync.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (data) => MonthCardsWidget(
              data: data,
              currency: card.currency,
              cardId: card.id,
            ),
          ),
          const SizedBox(height: 24),
          Text('Compras activas',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          purchasesAsync.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (purchases) {
              if (purchases.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text('Sin compras registradas',
                        style: TextStyle(
                            color: AppColors.textSecondaryLight)),
                  ),
                );
              }
              return Column(
                children: purchases
                    .map((p) =>
                        _PurchaseTile(purchase: p, card: card, ref: ref))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar tarjeta'),
        content: Text('¿Eliminar "${card.name}" y todas sus compras?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final repo = ref.read(cardsRepositoryProvider);
      await repo?.deleteCard(card.id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _PurchaseTile extends StatelessWidget {
  const _PurchaseTile({
    required this.purchase,
    required this.card,
    required this.ref,
  });
  final PurchaseData purchase;
  final CardData card;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final endYM = YearMonth.parse(purchase.startYearMonth)
        .addMonths(purchase.installmentCount - 1);
    final monthlyAmt = purchase.totalAmount / purchase.installmentCount;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(purchase.description),
        subtitle: Text('${purchase.installmentCount} cuotas · '
            'hasta ${endYM.toDisplay()}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(monthlyAmt.formatAs(card.currency),
                style: const TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600)),
            Text('/ mes',
                style: const TextStyle(
                    color: AppColors.textSecondaryLight, fontSize: 11)),
          ],
        ),
        onLongPress: () => _confirmDelete(context),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar compra'),
        content: Text('¿Eliminar "${purchase.description}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar',
                  style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final repo = ref.read(purchasesRepositoryProvider);
      await repo?.deletePurchase(purchase.id);
      ref.invalidate(monthlyTotalsForCardProvider(purchase.cardId));
      ref.invalidate(monthlyTotalsProvider);
    }
  }
}
