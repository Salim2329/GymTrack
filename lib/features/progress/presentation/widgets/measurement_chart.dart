import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/progress_logic.dart';

/// Courbe d'évolution d'une mesure. Les valeurs de [points] sont déjà
/// converties dans l'unité d'affichage.
class MeasurementChart extends StatelessWidget {
  const MeasurementChart({super.key, required this.points, required this.unit});

  final List<MetricPoint> points;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final first = points.first.date;
    double xOf(DateTime d) => d.difference(first).inMinutes / 1440;
    DateTime dateOf(double x) =>
        first.add(Duration(minutes: (x * 1440).round()));

    final spots = [for (final p in points) FlSpot(xOf(p.date), p.value)];

    var minX = spots.first.x;
    var maxX = spots.last.x;
    if (maxX - minX < 1) {
      // Un seul jour de données : on élargit pour que l'axe existe.
      minX -= 1;
      maxX += 1;
    }

    final values = points.map((p) => p.value);
    var minY = values.reduce(math.min);
    var maxY = values.reduce(math.max);
    var padding = (maxY - minY) * 0.15;
    if (padding < 1) padding = 1;
    minY -= padding;
    maxY += padding;

    final digits = (maxY - minY) < 10 ? 1 : 0;

    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minX: minX,
          maxX: maxX,
          minY: minY,
          maxY: maxY,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: (maxY - minY) / 4,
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
                interval: (maxY - minY) / 4,
                getTitlesWidget: (value, meta) => Text(
                  Formatters.decimal(value, digits: digits),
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
                reservedSize: 30,
                interval: (maxX - minX) / 3,
                getTitlesWidget: (value, meta) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    Formatters.shortDate(dateOf(value)),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touched) => [
                for (final spot in touched)
                  LineTooltipItem(
                    '${Formatters.shortDate(dateOf(spot.x))} : '
                    '${Formatters.decimal(spot.y)} $unit',
                    const TextStyle(color: Colors.white, fontSize: 12),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: false,
              color: AppColors.primary,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.primary.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
