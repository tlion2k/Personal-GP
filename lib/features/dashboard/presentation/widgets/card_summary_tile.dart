import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/extensions/currency_format.dart';
import '../../../../shared/extensions/year_month.dart';

class CardSummaryTile extends StatelessWidget {
  const CardSummaryTile({
    super.key,
    required this.card,
    required this.currentMonthTotal,
    required this.onTap,
  });

  final CardData card;
  final double currentMonthTotal;
  final VoidCallback onTap;

  Color _usageColor(double pct) {
    if (pct >= 0.85) return AppColors.danger;
    if (pct >= 0.60) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    final color = Color(int.parse(card.colorHex.replaceFirst('#', '0xFF')));
    final now = YearMonth.now().toDisplay();
    final limit = card.limitAmount;
    final hasLimit = limit != null && limit > 0;
    final usagePct = hasLimit ? (currentMonthTotal / limit).clamp(0.0, 1.0) : 0.0;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.credit_card,
                        color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(card.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(card.currency,
                            style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(currentMonthTotal.formatAs(card.currency),
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: AppColors.accent)),
                      Text(now,
                          style: Theme.of(context).textTheme.labelMedium),
                    ],
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right,
                      color: AppColors.textSecondaryLight),
                ],
              ),
              if (hasLimit) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: usagePct,
                          minHeight: 6,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .outline
                              .withAlpha(80),
                          valueColor: AlwaysStoppedAnimation(
                              _usageColor(usagePct)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${(usagePct * 100).toStringAsFixed(0)}% de ${limit.formatAs(card.currency)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: _usageColor(usagePct),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
