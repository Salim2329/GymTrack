import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../exercises/domain/entities/exercise.dart';
import '../../../exercises/presentation/providers/exercise_providers.dart';
import '../../domain/entities/workout_plan.dart';
import '../providers/workout_plan_providers.dart';
import '../../../active_workout/presentation/providers/active_workout_providers.dart';
import '../../../active_workout/presentation/widgets/start_session_helpers.dart';
import '../../../../shared/widgets/primary_button.dart';

class PlanDetailPage extends ConsumerWidget {
  const PlanDetailPage({super.key, required this.planId});

  final String planId;

  Future<void> _start(
    BuildContext context,
    WidgetRef ref,
    WorkoutPlan plan,
    List<PlanExercise> items,
    Map<String, Exercise> catalog,
  ) async {
    if (await offerResumeIfActive(context, ref)) return;
    try {
      await ref
          .read(activeSessionProvider.notifier)
          .startFromPlan(plan: plan, items: items, catalog: catalog);
      if (context.mounted) context.push(AppRoutes.activeWorkout);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(Failure.from(error).message)));
      }
    }
  }

  Future<void> _toggleArchive(
    BuildContext context,
    WidgetRef ref,
    WorkoutPlan plan,
  ) async {
    final archive = plan.isActive;
    final ok = await ref
        .read(workoutPlanControllerProvider.notifier)
        .setArchived(plan.id, archive);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(archive ? 'Programme archivé.' : 'Programme réactivé.'),
        ),
      );
    } else {
      final error = ref.read(workoutPlanControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    WorkoutPlan plan,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Supprimer ce programme ?',
      message:
          'Le programme « ${plan.name} » et sa liste d\'exercices seront '
          'supprimés. Cette action est définitive. Tu peux aussi l\'archiver.',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final ok = await ref
        .read(workoutPlanControllerProvider.notifier)
        .delete(plan.id);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Programme supprimé.')),
      );
      context.pop();
    } else {
      final error = ref.read(workoutPlanControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(planByIdProvider(planId));
    final itemsAsync = ref.watch(planExercisesProvider(planId));
    final catalog = ref.watch(allExercisesProvider).value ?? const <Exercise>[];
    final byId = {for (final e in catalog) e.id: e};
    final isBusy = ref.watch(workoutPlanControllerProvider).isLoading;

    if (isBusy) return const Scaffold(body: LoadingView());

    return planAsync.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(message: Failure.from(error).message),
      ),
      data: (plan) {
        if (plan == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const ErrorView(message: 'Programme introuvable.'),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(plan.name),
            actions: [
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      context.push(AppRoutes.planEdit(plan.id));
                    case 'archive':
                      _toggleArchive(context, ref, plan);
                    case 'delete':
                      _delete(context, ref, plan);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Modifier')),
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(plan.isActive ? 'Archiver' : 'Désarchiver'),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Supprimer'),
                  ),
                ],
              ),
            ],
          ),
          body: itemsAsync.when(
            loading: () => const LoadingView(),
            error: (error, _) => ErrorView(
              message: Failure.from(error).message,
              onRetry: () => ref.invalidate(planExercisesProvider(planId)),
            ),
            data: (items) => ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    Chip(label: Text(plan.goalType.label)),
                    if (!plan.isActive) const Chip(label: Text('Archivé')),
                  ],
                ),
                if (plan.description != null &&
                    plan.description!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(plan.description!, style: AppTextStyles.body),
                ],
                if (plan.isActive && items.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Démarrer la séance',
                    icon: Icons.play_arrow,
                    onPressed: () => _start(context, ref, plan, items, byId),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text('Exercices (${items.length})', style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.sm),
                if (items.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.lg,
                      ),
                      child: EmptyStateView(
                        icon: Icons.fitness_center,
                        title: 'Aucun exercice dans ce programme',
                        actionLabel: 'Ajouter des exercices',
                        onAction: () =>
                            context.push(AppRoutes.planEdit(plan.id)),
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < items.length; i++)
                    _PlanExerciseTile(
                      position: i + 1,
                      item: items[i],
                      exercise: byId[items[i].exerciseId],
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PlanExerciseTile extends StatelessWidget {
  const _PlanExerciseTile({
    required this.position,
    required this.item,
    required this.exercise,
  });

  final int position;
  final PlanExercise item;
  final Exercise? exercise;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '$position.',
                  style: AppTextStyles.body.copyWith(color: AppColors.primary),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise?.name ?? 'Exercice supprimé',
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${item.targetSets} × ${item.targetReps} · '
                      'repos ${Formatters.restTime(item.restSeconds)}',
                      style: AppTextStyles.caption,
                    ),
                    if (item.notes != null && item.notes!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(item.notes!, style: AppTextStyles.caption),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
