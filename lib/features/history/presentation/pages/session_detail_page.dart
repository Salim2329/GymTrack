import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/stat_card.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/session_detail.dart';
import '../providers/history_providers.dart';

class SessionDetailPage extends ConsumerWidget {
  const SessionDetailPage({super.key, required this.sessionId});

  final String sessionId;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    SessionDetail detail,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Supprimer cette séance ?',
      message:
          '« ${detail.summary.name} » du '
          '${Formatters.date(detail.summary.startedAt)} sera supprimée avec '
          'toutes ses séries. Tes statistiques seront recalculées. '
          'Cette action est définitive.',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final ok = await ref
        .read(historyControllerProvider.notifier)
        .delete(sessionId);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Séance supprimée.')),
      );
      context.pop();
    } else {
      final error = ref.read(historyControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(sessionDetailProvider(sessionId));
    final inPounds =
        ref.watch(userProfileProvider).value?.weightUnit == WeightUnit.lb;
    final isDeleting = ref.watch(historyControllerProvider).isLoading;

    if (isDeleting) return const Scaffold(body: LoadingView());

    return detailAsync.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          message: Failure.from(error).message,
          onRetry: () => ref.invalidate(sessionDetailProvider(sessionId)),
        ),
      ),
      data: (detail) {
        if (detail == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const ErrorView(message: 'Séance introuvable.'),
          );
        }
        final summary = detail.summary;

        return Scaffold(
          appBar: AppBar(
            title: Text(summary.name, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Supprimer la séance',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, ref, detail),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(
                '${Formatters.dateWithWeekday(summary.startedAt)} '
                '${summary.startedAt.year}',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppSpacing.md),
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
                value: '${detail.completedSets} / ${detail.totalSets}',
                label: 'Séries validées',
              ),
              const SizedBox(height: AppSpacing.lg),
              if (detail.exercises.isEmpty)
                const Text(
                  "Le détail des exercices n'est pas disponible pour cette séance.",
                  style: AppTextStyles.caption,
                )
              else
                for (final exercise in detail.exercises)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _ExerciseCard(
                      exercise: exercise,
                      inPounds: inPounds,
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise, required this.inPounds});

  final ExerciseDetail exercise;
  final bool inPounds;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(exercise.name, style: AppTextStyles.title),
                ),
                Text(
                  Formatters.volume(exercise.volumeKg, inPounds: inPounds),
                  style: AppTextStyles.body.copyWith(color: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final set in exercise.sets)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text('${set.number}', style: AppTextStyles.body),
                    ),
                    Expanded(
                      child: Text(
                        '${Formatters.weight(set.weightKg, inPounds: inPounds)} × ${set.reps}',
                        style: AppTextStyles.body,
                      ),
                    ),
                    if (set.isCompleted)
                      const Icon(
                        Icons.check_circle,
                        size: 20,
                        color: AppColors.primary,
                        semanticLabel: 'Série validée',
                      )
                    else
                      const Text('Non validée', style: AppTextStyles.caption),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
