import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/stat_card.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/session_summary.dart';

class WorkoutSummaryPage extends ConsumerWidget {
  const WorkoutSummaryPage({super.key, required this.summary});

  final SessionSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inPounds =
        ref.watch(userProfileProvider).value?.weightUnit == WeightUnit.lb;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Séance terminée'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const Center(
            child: Icon(Icons.check_circle, size: 64, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(child: Text(summary.name, style: AppTextStyles.headline)),
          Center(
            child: Text(
              Formatters.shortDate(summary.finishedAt),
              style: AppTextStyles.caption,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  value: Formatters.duration(summary.duration),
                  label: 'Durée',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: StatCard(
                  value: Formatters.volume(
                    summary.totalVolumeKg,
                    inPounds: inPounds,
                  ),
                  label: 'Volume',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          StatCard(
            value: '${summary.completedSets} / ${summary.totalSets}',
            label: 'Séries validées',
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Exercices'),
          const SizedBox(height: AppSpacing.sm),
          for (final exercise in summary.exercises)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(exercise.name, style: AppTextStyles.body),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${exercise.completedSets} / ${exercise.totalSets} séries',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        Formatters.volume(
                          exercise.volumeKg,
                          inPounds: inPounds,
                        ),
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: PrimaryButton(
            label: 'Retour au tableau de bord',
            onPressed: () => context.go(AppRoutes.dashboard),
          ),
        ),
      ),
    );
  }
}
