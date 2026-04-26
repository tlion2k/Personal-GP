import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/extensions/currency_format.dart';
import '../../../../shared/extensions/year_month.dart';

class MonthlyChart extends StatelessWidget {
  const MonthlyChart({
    super.key,
    required this.data,
    required this.currency,
  });

  final Map<String, double> data;
  final String currency;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || data.values.every((v) => v == 0)) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Sin deuda proyectada', style: TextStyle(color: AppColors.textSecondaryLight)),
        ),
      );
    }

    final keys = data.keys.toList();
    final maxVal = data.values.reduce((a, b) => a > b ? a : b);

    return BarChart(
      BarChartData(
        maxY: maxVal * 1.2,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final key = keys[group.x];
              final ym = YearMonth.parse(key);
              return BarTooltipItem(
                '${ym.toDisplay()}\n${rod.toY.formatAs(currency)}',
                const TextStyle(color: Colors.white, fontSize: 11),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= keys.length) return const SizedBox();
                final ym = YearMonth.parse(keys[index]);
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(ym.toDisplay(),
                      style: const TextStyle(fontSize: 9, color: AppColors.textSecondaryLight)),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: AppColors.borderLight,
            strokeWidth: 0.5,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(keys.length, (i) {
          final amount = data[keys[i]] ?? 0;
          final isCurrentMonth = i == 0;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: amount,
                color: isCurrentMonth ? AppColors.accent : AppColors.accent.withAlpha(160),
                width: 14,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ],
          );
        }),
      ),
    );
  }
}
