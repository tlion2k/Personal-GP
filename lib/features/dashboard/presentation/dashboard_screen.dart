import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/extensions/currency_format.dart';
import '../../../shared/extensions/year_month.dart';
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
