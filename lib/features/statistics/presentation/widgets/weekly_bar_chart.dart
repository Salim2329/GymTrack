import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/stats_logic.dart';

/// Histogramme hebdomadaire. [valueOf] retourne la valeur affichée (déjà
/// convertie dans l'unité de l'utilisateur) ; [tooltip] le texte au toucher.
class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({
    super.key,
    required this.buckets,
    required this.valueOf,
    required this.tooltip,
    this.integerAxis = false,
  });

  final List<WeekBucket> buckets;
  final double Function(WeekBucket) valueOf;
  final String Function(WeekBucket) tooltip;

  /// Axe vertical en nombres entiers (nombre de séances).
  final bool integerAxis;

  @override
  Widget build(BuildContext context) {
    final values = buckets.map(valueOf).toList();
    final maxValue = values.fold<double>(0, math.max);

    var maxY = maxValue <= 0 ? 1.0 : maxValue * 1.2;
    double? leftInterval;
    if (integerAxis) {
      maxY = maxValue.ceil() + 1.0;
      leftInterval = math.max(1, (maxY / 4).ceil()).toDouble();
    }
    final step = math.max(1, (buckets.length / 4).ceil());

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          minY: 0,
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: leftInterval,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.divider, strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                interval: leftInterval,
                getTitlesWidget: (value, meta) => Text(
                  Formatters.decimal(value, digits: 0),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= buckets.length || i % step != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      Formatters.shortDate(buckets[i].start),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  BarTooltipItem(
                    tooltip(buckets[group.x]),
                    const TextStyle(color: Colors.white, fontSize: 12),
                  ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < buckets.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: values[i],
                    color: AppColors.primary,
                    width: buckets.length > 12 ? 6 : 12,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
