import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';

const sliceColors = [
  Color(0xFFA3E635),
  Color(0xFF38BDF8),
  Color(0xFFFB923C),
  Color(0xFFF472B6),
  Color(0xFFA78BFA),
  Color(0xFFFACC15),
  Color(0xFF2DD4BF),
  Color(0xFFF87171),
];

class DistributionSlice {
  const DistributionSlice({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;
}

/// Camembert avec légende textuelle (la couleur n'est jamais seule porteuse
/// de l'information).
class DistributionPieChart extends StatelessWidget {
  const DistributionPieChart({super.key, required this.slices});

  final List<DistributionSlice> slices;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold(0, (sum, s) => sum + s.value);
    if (total == 0) return const SizedBox.shrink();

    return Column(
      children: [
        SizedBox(
          height: 160,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 36,
              sections: [
                for (final s in slices)
                  PieChartSectionData(
                    value: s.value.toDouble(),
                    color: s.color,
                    radius: 48,
                    showTitle: false,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final s in slices)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: s.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(s.label, style: AppTextStyles.body)),
                Text(
                  '${(s.value / total * 100).round()} % · ${s.value} '
                  '${s.value == 1 ? 'série' : 'séries'}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
