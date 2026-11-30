import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/body_measurement.dart';
import '../../domain/progress_logic.dart';
import '../providers/progress_providers.dart';
import 'compare_card.dart';
import 'measurement_chart.dart';
import 'measurement_tile.dart';
import 'metric_format.dart';

/// Contenu de l'onglet « Corps » : graphique, comparaison et historique.
class BodyProgressView extends ConsumerWidget {
  const BodyProgressView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final measurementsAsync = ref.watch(measurementsProvider);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        PrimaryButton(
          label: 'Ajouter une mesure',
          icon: Icons.add,
          onPressed: () => context.push(AppRoutes.measurementNew),
        ),
        const SizedBox(height: AppSpacing.lg),
        measurementsAsync.when(
          loading: () => const SizedBox(height: 160, child: LoadingView()),
          error: (error, _) => SizedBox(
            height: 240,
            child: ErrorView(
              message: Failure.from(error).message,
              onRetry: () => ref.invalidate(measurementsProvider),
            ),
          ),
          data: (measurements) => measurements.isEmpty
              ? const Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: EmptyStateView(
                      icon: Icons.monitor_weight_outlined,
                      title: 'Aucune mesure',
                      message:
                          'Ajoute ton poids ou tes mensurations pour suivre '
                          'ta progression dans le temps.',
                    ),
                  ),
                )
              : _Content(measurements: measurements),
        ),
      ],
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({required this.measurements});

  final List<BodyMeasurement> measurements;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(progressViewProvider);
    final notifier = ref.read(progressViewProvider.notifier);
    final inPounds =
        ref.watch(userProfileProvider).value?.weightUnit == WeightUnit.lb;

    final points = ProgressLogic.series(
      measurements,
      view.metric,
      since: view.period.startDate(DateTime.now()),
    );
    final displayPoints = [
      for (final p in points)
        MetricPoint(
          p.date,
          MetricFormat.toDisplay(view.metric, p.value, inPounds: inPounds),
        ),
    ];
    final unit = MetricFormat.unit(view.metric, inPounds: inPounds);
    final change = ProgressLogic.change(points);

    String summary;
    if (points.isEmpty) {
      summary = '';
    } else if (change == null) {
      summary =
          'Dernière valeur : '
          '${MetricFormat.value(view.metric, points.last.value, inPounds: inPounds)}. '
          'Ajoute une autre mesure pour voir une évolution.';
    } else {
      summary =
          'Dernière valeur : '
          '${MetricFormat.value(view.metric, change.last.value, inPounds: inPounds)}. '
          'Variation sur la période : '
          '${MetricFormat.delta(view.metric, change.delta, inPounds: inPounds)}.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final metric in BodyMetric.values)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(metric.label),
                    selected: view.metric == metric,
                    onSelected: (_) => notifier.setMetric(metric),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final period in ProgressPeriod.values)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(period.label),
                    selected: view.period == period,
                    onSelected: (_) => notifier.setPeriod(period),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${view.metric.label} ($unit)',
                  style: AppTextStyles.title,
                ),
                const SizedBox(height: AppSpacing.md),
                if (points.isEmpty)
                  Text(
                    'Aucune valeur de « ${view.metric.label.toLowerCase()} » '
                    'sur cette période.',
                    style: AppTextStyles.caption,
                  )
                else ...[
                  Semantics(
                    label: 'Graphique d\'évolution : $summary',
                    child: MeasurementChart(points: displayPoints, unit: unit),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(summary, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
        ),
        if (measurements.length >= 2) ...[
          const SizedBox(height: AppSpacing.md),
          CompareCard(measurements: measurements, inPounds: inPounds),
        ],
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Historique des mesures'),
        const SizedBox(height: AppSpacing.sm),
        for (final measurement in measurements)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: MeasurementTile(
              measurement: measurement,
              inPounds: inPounds,
              onTap: () =>
                  context.push(AppRoutes.measurementEdit(measurement.id)),
            ),
          ),
      ],
    );
  }
}
