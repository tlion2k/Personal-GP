import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/extensions/year_month.dart';
import '../../../shared/providers/app_providers.dart';
import 'card_detail_screen.dart';
import '../../../features/dashboard/presentation/widgets/card_summary_tile.dart';

class CardsScreen extends ConsumerWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardsAsync = ref.watch(cardsStreamProvider);
    final defaultCardId = ref.watch(defaultCardIdProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tarjetas')),
      body: cardsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (cards) {
          if (cards.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.credit_card_off_outlined,
                      size: 64, color: AppColors.textSecondaryLight),
                  SizedBox(height: 16),
                  Text('No hay tarjetas',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w600)),
                  SizedBox(height: 8),
                  Text('Toca + para agregar tu primera tarjeta',
                      style:
                          TextStyle(color: AppColors.textSecondaryLight)),
                ],
              ),
            );
          }

          final effectiveDefaultId =
              defaultCardId ?? cards.first.id;
          final currentMonthKey = YearMonth.now().toKey();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: cards.map((card) {
              final isDefault = card.id == effectiveDefaultId;
              final repo = ref.read(purchasesRepositoryProvider);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isDefault)
                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 4),
                        child: Row(
                          children: [
                            Icon(Icons.star_rounded,
                                size: 13, color: AppColors.accent),
                            SizedBox(width: 4),
                            Text('Tarjeta principal',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    FutureBuilder<Map<String, double>>(
                      future: repo?.getMonthlyTotalsForCard(
                          card.id, months: 1),
                      builder: (context, snap) {
                        final total =
                            snap.data?[currentMonthKey] ?? 0;
                        return CardSummaryTile(
                          card: card,
                          currentMonthTotal: total,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  CardDetailScreen(card: card),
                            ),
                          ).then((_) {
                            ref.invalidate(cardsStreamProvider);
                          }),
                        );
                      },
                    ),
                  ],
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
