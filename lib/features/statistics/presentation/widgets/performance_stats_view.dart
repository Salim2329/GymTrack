import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/stat_card.dart';
import '../../../exercises/domain/entities/exercise_category.dart';
import '../../../exercises/presentation/providers/exercise_providers.dart';
import '../../../history/domain/entities/workout_session_summary.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../progress/domain/entities/body_measurement.dart';
import '../../../progress/domain/progress_logic.dart';
import '../../../progress/presentation/widgets/measurement_chart.dart';
import '../../../progress/presentation/widgets/metric_format.dart';
import '../../domain/stats_logic.dart';
import '../providers/stats_providers.dart';
import 'distribution_pie_chart.dart';
import 'weekly_bar_chart.dart';

const _weekOptions = {4: '4 sem.', 8: '8 sem.', 12: '12 sem.', 26: '6 mois'};

/// Contenu de l'onglet « Performances ».
class PerformanceStatsView extends ConsumerWidget {
  const PerformanceStatsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(completedSessionsProvider);

    return sessionsAsync.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(
        message: Failure.from(error).message,
        onRetry: () => ref.invalidate(completedSessionsProvider),
      ),
      data: (sessions) => sessions.isEmpty
          ? const EmptyStateView(
              icon: Icons.bar_chart,
              title: 'Aucune séance terminée',
              message:
                  'Termine une séance : tes statistiques et tes records '
                  'apparaîtront ici.',
            )
          : _Content(sessions: sessions),
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({required this.sessions});

  final List<WorkoutSessionSummary> sessions;

  /// Poids converti dans l'unité d'affichage (le volume et les charges
  /// sont stockés en kg).
  double _display(double kg, bool inPounds) =>
      MetricFormat.toDisplay(BodyMetric.weight, kg, inPounds: inPounds);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final view = ref.watch(statsViewProvider);
    final notifier = ref.read(statsViewProvider.notifier);
    final inPounds =
        ref.watch(userProfileProvider).value?.weightUnit == WeightUnit.lb;
    final categories =
        ref.watch(categoriesProvider).value ?? const <ExerciseCategory>[];

    final overview = StatsLogic.overview(sessions, now);
    final buckets = StatsLogic.weeklyBuckets(
      sessions,
      weeks: view.weeks,
      now: now,
    );
    final average = StatsLogic.averagePerWeek(buckets);
    final distribution = StatsLogic.muscleDistribution(
      sessions,
      since: buckets.first.start,
    );
    final options = StatsLogic.exerciseOptions(sessions);
    final selectedId = options.any((o) => o.id == view.exerciseId)
        ? view.exerciseId
        : (options.isEmpty ? null : options.first.id);
    final series = selectedId == null
        ? <MetricPoint>[]
        : StatsLogic.maxWeightSeries(sessions, selectedId);
    final records = selectedId == null
        ? null
        : StatsLogic.recordsFor(sessions, selectedId);
    final allRecords = StatsLogic.allRecords(sessions);

    final unit = inPounds ? 'lb' : 'kg';

    // Camembert : catégories triées par nombre de séries, couleur stable
    // selon l'ordre des catégories.
    final slices = [
      for (final entry
          in (distribution.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value))))
        DistributionSlice(
          label:
              categories
                  .where((c) => c.id == entry.key)
                  .map((c) => c.displayName)
                  .firstOrNull ??
              entry.key,
          value: entry.value,
          color:
              sliceColors[(categories
                      .indexWhere((c) => c.id == entry.key)
                      .clamp(0, 7)) %
                  sliceColors.length],
        ),
    ];

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                value: '${overview.totalSessions}',
                label: 'Séances au total',
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                value: '${overview.sessionsThisWeek}',
                label: 'Cette semaine',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: StatCard(
                value: '${overview.sessionsThisMonth}',
                label: 'Ce mois-ci',
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                value: Formatters.volume(
                  overview.totalVolumeKg,
                  inPounds: inPounds,
                ),
                label: 'Volume total',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: StatCard(
                value: Formatters.duration(overview.totalDuration),
                label: 'Durée totale',
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                value: Formatters.duration(overview.averageDuration),
                label: 'Durée moyenne',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final entry in _weekOptions.entries)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: view.weeks == entry.key,
                    onSelected: (_) => notifier.setWeeks(entry.key),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SectionCard(
          title: 'Séances par semaine',
          caption:
              'Moyenne : ${Formatters.decimal(average)} '
              '${average == 1 ? 'séance' : 'séances'} par semaine.',
          child: WeeklyBarChart(
            buckets: buckets,
            integerAxis: true,
            valueOf: (b) => b.sessions.toDouble(),
            tooltip: (b) =>
                'Sem. du ${Formatters.shortDate(b.start)} : '
                '${b.sessions} ${b.sessions == 1 ? 'séance' : 'séances'}',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: 'Volume par semaine ($unit)',
          child: WeeklyBarChart(
            buckets: buckets,
            valueOf: (b) => _display(b.volumeKg, inPounds),
            tooltip: (b) =>
                'Sem. du ${Formatters.shortDate(b.start)} : '
                '${Formatters.volume(b.volumeKg, inPounds: inPounds)}',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionCard(
          title: 'Répartition par groupe musculaire',
          caption: 'Séries validées sur la période affichée.',
          child: slices.isEmpty
              ? const Text(
                  'Pas encore de données : la répartition apparaît pour les '
                  'séances terminées depuis la mise à jour des statistiques.',
                  style: AppTextStyles.caption,
                )
              : DistributionPieChart(slices: slices),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Progression et records'),
        const SizedBox(height: AppSpacing.sm),
        if (options.isEmpty)
          const Text(
            'Les records et la progression des charges apparaissent pour les '
            'séances terminées depuis la mise à jour des statistiques.',
            style: AppTextStyles.caption,
          )
        else ...[
          DropdownButton<String>(
            isExpanded: true,
            value: selectedId,
            onChanged: notifier.setExercise,
            items: [
              for (final option in options)
                DropdownMenuItem(
                  value: option.id,
                  child: Text(
                    '${option.name} (${option.sessionCount} '
                    '${option.sessionCount == 1 ? 'séance' : 'séances'})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _SectionCard(
            title: 'Charge maximale par séance ($unit)',
            child: series.isEmpty
                ? const Text('Aucune donnée.', style: AppTextStyles.caption)
                : MeasurementChart(
                    points: [
                      for (final p in series)
                        MetricPoint(p.date, _display(p.value, inPounds)),
                    ],
                    unit: unit,
                  ),
          ),
          if (records != null) ...[
            const SizedBox(height: AppSpacing.md),
            _RecordsCard(records: records, inPounds: inPounds),
          ],
        ],
        if (allRecords.length > 1) ...[
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Tous les records de charge'),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  for (final r in allRecords)
                    if (r.maxWeight != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(r.name, style: AppTextStyles.body),
                            ),
                            Text(
                              '${Formatters.weight(r.maxWeight!.weightKg, inPounds: inPounds)}'
                              ' × ${r.maxWeight!.reps}',
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.caption});

  final String title;
  final String? caption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.title),
            if (caption != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(caption!, style: AppTextStyles.caption),
            ],
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}

class _RecordsCard extends StatelessWidget {
  const _RecordsCard({required this.records, required this.inPounds});

  final ExerciseRecords records;
  final bool inPounds;

  @override
  Widget build(BuildContext context) {
    final max = records.maxWeight;
    final volume = records.maxSessionVolume;
    final estimate = records.estimated1Rm;

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: AppTextStyles.caption)),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.body,
            ),
          ),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Records : ${records.name}', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.sm),
            if (max != null)
              row(
                'Charge maximale enregistrée',
                '${Formatters.weight(max.weightKg, inPounds: inPounds)} × ${max.reps}'
                    ' (${Formatters.shortDate(max.date)})',
              ),
            if (volume != null)
              row(
                'Volume maximal sur une séance',
                '${Formatters.volume(volume.volumeKg, inPounds: inPounds)}'
                    ' (${Formatters.shortDate(volume.date)})',
              ),
            if (records.bestRepsByWeight.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Meilleures répétitions par charge',
                style: AppTextStyles.caption,
              ),
              for (final r in records.bestRepsByWeight.take(5))
                row(
                  Formatters.weight(r.weightKg, inPounds: inPounds),
                  '${r.reps} ${r.reps == 1 ? 'répétition' : 'répétitions'}'
                  ' (${Formatters.shortDate(r.date)})',
                ),
            ],
            if (estimate != null) ...[
              const Divider(height: AppSpacing.lg),
              row(
                '1RM estimé (formule d\'Epley)',
                '≈ ${Formatters.weight(estimate.valueKg, inPounds: inPounds)}',
              ),
              Text(
                'Estimation calculée avec ${Formatters.weight(estimate.fromWeightKg, inPounds: inPounds)} '
                '× ${estimate.fromReps} (1RM ≈ charge × (1 + répétitions / 30)). '
                'Ce n\'est pas une charge réellement soulevée.',
                style: AppTextStyles.caption,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
