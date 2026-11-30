import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/body_measurement.dart';
import 'metric_format.dart';

class MeasurementTile extends StatelessWidget {
  const MeasurementTile({
    super.key,
    required this.measurement,
    required this.onTap,
    this.inPounds = false,
  });

  final BodyMeasurement measurement;
  final VoidCallback onTap;
  final bool inPounds;

  @override
  Widget build(BuildContext context) {
    final summary = [
      for (final metric in BodyMetric.values)
        if (measurement.value(metric) != null)
          '${metric.label} ${MetricFormat.value(metric, measurement.value(metric)!, inPounds: inPounds)}',
    ].join(' · ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${Formatters.dateWithWeekday(measurement.recordedAt)} '
                      '${measurement.recordedAt.year}',
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(summary, style: AppTextStyles.caption),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
