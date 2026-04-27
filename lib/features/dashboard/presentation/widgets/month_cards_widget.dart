import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/extensions/currency_format.dart';
import '../../../../shared/extensions/year_month.dart';
import '../../../../shared/providers/app_providers.dart';

class MonthCardsWidget extends ConsumerStatefulWidget {
  const MonthCardsWidget({
    super.key,
    required this.data,
    required this.currency,
    required this.cardId,
  });

  final Map<String, double> data;
  final String currency;
  final int cardId;

  @override
  ConsumerState<MonthCardsWidget> createState() => _MonthCardsWidgetState();
}

class _MonthCardsWidgetState extends ConsumerState<MonthCardsWidget> {
  late String _selectedKey;

  @override
  void initState() {
    super.initState();
    final now = YearMonth.now().toKey();
    _selectedKey =
        widget.data.containsKey(now) ? now : widget.data.keys.first;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty || widget.data.values.every((v) => v == 0)) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text('Sin deuda proyectada',
              style: TextStyle(color: AppColors.textSecondaryLight)),
        ),
      );
    }

    final keys = widget.data.keys.toList();
    final maxVal = widget.data.values.reduce((a, b) => a > b ? a : b);
    final currentKey = YearMonth.now().toKey();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 88,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: keys.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final key = keys[i];
              final amount = widget.data[key] ?? 0;
              return _MonthCard(
                yearMonth: YearMonth.parse(key),
                barPct: maxVal > 0 ? (amount / maxVal).clamp(0.0, 1.0) : 0.0,
                isSelected: key == _selectedKey,
                isCurrentMonth: key == currentKey,
                onTap: () => setState(() => _selectedKey = key),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _BreakdownPanel(
            key: ValueKey(_selectedKey),
            cardId: widget.cardId,
            yearMonthKey: _selectedKey,
            currency: widget.currency,
            totalAmount: widget.data[_selectedKey] ?? 0,
          ),
        ),
      ],
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.yearMonth,
    required this.barPct,
    required this.isSelected,
    required this.isCurrentMonth,
    required this.onTap,
  });

  final YearMonth yearMonth;
  final double barPct;
  final bool isSelected;
  final bool isCurrentMonth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final currentYear = YearMonth.now().year;
    final bgColor = isSelected
        ? AppColors.accent
        : Theme.of(context).colorScheme.surface;
    final monthColor = isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final yearColor = isSelected ? Colors.white70 : AppColors.textSecondaryLight;
    final barBg = isSelected
        ? Colors.white.withAlpha(60)
        : AppColors.accent.withAlpha(40);
    final barFill = isSelected ? Colors.white : AppColors.accent;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 64,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: isCurrentMonth && !isSelected
              ? Border.all(color: AppColors.accent, width: 1.5)
              : Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 0.5),
        ),
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              children: [
                Text(
                  yearMonth.toAbbr(),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: monthColor,
                    letterSpacing: 0.5,
                  ),
                ),
                if (yearMonth.year != currentYear)
                  Text(
                    yearMonth.shortYear,
                    style: TextStyle(fontSize: 10, color: yearColor),
                  ),
              ],
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: barPct,
                minHeight: 5,
                backgroundColor: barBg,
                valueColor: AlwaysStoppedAnimation(barFill),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownPanel extends ConsumerWidget {
  const _BreakdownPanel({
    super.key,
    required this.cardId,
    required this.yearMonthKey,
    required this.currency,
    required this.totalAmount,
  });

  final int cardId;
  final String yearMonthKey;
  final String currency;
  final double totalAmount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ym = YearMonth.parse(yearMonthKey);
    final breakdownAsync = ref.watch(
      monthBreakdownProvider((cardId: cardId, yearMonth: yearMonthKey)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              ym.toDisplay(),
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            if (totalAmount > 0)
              Text(
                totalAmount.formatAs(currency),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.bold,
                    ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        breakdownAsync.when(
          loading: () => const SizedBox(
            height: 40,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (e, _) => Text('Error: $e'),
          data: (items) {
            if (items.isEmpty) {
              return const Text(
                'Sin deuda este mes',
                style: TextStyle(
                    color: AppColors.textSecondaryLight, fontSize: 13),
              );
            }
            return Column(
              children: items.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.description,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              'Cuota ${item.installmentNumber} de ${item.installmentCount}',
                              style: const TextStyle(
                                color: AppColors.textSecondaryLight,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        item.amount.formatAs(currency),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
