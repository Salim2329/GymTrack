import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/body_measurement.dart';
import '../../domain/progress_logic.dart';
import 'metric_format.dart';

/// Compare deux mesures datées : valeurs et écart pour chaque mensuration.
class CompareCard extends StatefulWidget {
  const CompareCard({
    super.key,
    required this.measurements,
    required this.inPounds,
  });

  /// De la plus récente à la plus ancienne ; au moins deux éléments.
  final List<BodyMeasurement> measurements;
  final bool inPounds;

  @override
  State<CompareCard> createState() => _CompareCardState();
}

class _CompareCardState extends State<CompareCard> {
  String? _aId;
  String? _bId;

  BodyMeasurement? _find(String? id) {
    for (final m in widget.measurements) {
      if (m.id == id) return m;
    }
    return null;
  }

  String _label(BodyMeasurement m) => '${Formatters.date(m.recordedAt)}';

  @override
  Widget build(BuildContext context) {
    final list = widget.measurements;
    // Par défaut : la plus ancienne (A) contre la plus récente (B).
    final a = _find(_aId) ?? list.last;
    final b = _find(_bId) ?? list.first;
    final rows = ProgressLogic.compare(a, b);

    DropdownButton<String> picker(
      String label,
      BodyMeasurement selected,
      ValueChanged<String?> onChanged,
    ) {
      return DropdownButton<String>(
        isExpanded: true,
        value: selected.id,
        onChanged: onChanged,
        items: [
          for (final m in list)
            DropdownMenuItem(value: m.id, child: Text(_label(m))),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Comparer deux mesures', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Avant (A)', style: AppTextStyles.caption),
                      picker('A', a, (v) => setState(() => _aId = v)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Après (B)', style: AppTextStyles.caption),
                      picker('B', b, (v) => setState(() => _bId = v)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (rows.isEmpty)
              const Text(
                'Aucune valeur à comparer.',
                style: AppTextStyles.caption,
              )
            else
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          row.metric.label,
                          style: AppTextStyles.body,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          row.a == null
                              ? '—'
                              : MetricFormat.value(
                                  row.metric,
                                  row.a!,
                                  inPounds: widget.inPounds,
                                ),
                          style: AppTextStyles.body,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          row.b == null
                              ? '—'
                              : MetricFormat.value(
                                  row.metric,
                                  row.b!,
                                  inPounds: widget.inPounds,
                                ),
                          style: AppTextStyles.body,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          row.delta == null
                              ? '—'
                              : MetricFormat.delta(
                                  row.metric,
                                  row.delta!,
                                  inPounds: widget.inPounds,
                                ),
                          textAlign: TextAlign.end,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
