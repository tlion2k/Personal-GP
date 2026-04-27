import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/extensions/currency_format.dart';

class CardBanner extends StatelessWidget {
  const CardBanner({
    super.key,
    required this.card,
    required this.color,
    required this.currentMonthTotal,
  });

  final CardData card;
  final Color color;
  final double currentMonthTotal;

  Color _usageColor(double pct) {
    if (pct >= 0.85) return AppColors.danger;
    if (pct >= 0.60) return AppColors.warning;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    final limit = card.limitAmount;
    final hasLimit = limit != null && limit > 0;
    final usagePct =
        hasLimit ? (currentMonthTotal / limit).clamp(0.0, 1.0) : 0.0;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withAlpha(180)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(card.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(card.currency,
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const Spacer(),
              Text('Cierre día ${card.closingDay}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(width: 12),
              Text('Pago día ${card.paymentDay}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
          if (hasLimit) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Usado ${currentMonthTotal.formatAs(card.currency)}',
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
                Text(
                  'Disponible ${(limit - currentMonthTotal).clamp(0.0, limit).formatAs(card.currency)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: usagePct,
                minHeight: 5,
                backgroundColor: Colors.white.withAlpha(60),
                valueColor: AlwaysStoppedAnimation(_usageColor(usagePct)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
