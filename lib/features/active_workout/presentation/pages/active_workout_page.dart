import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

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
import '../../../../shared/widgets/primary_button.dart';
import '../../../exercises/domain/entities/exercise.dart';
import '../../../exercises/presentation/providers/exercise_providers.dart';
import '../../domain/entities/active_session.dart';
import '../../domain/session_logic.dart';
import '../providers/active_workout_providers.dart';
import '../widgets/rest_timer_card.dart';
import '../widgets/set_row.dart';

class ActiveWorkoutPage extends ConsumerStatefulWidget {
  const ActiveWorkoutPage({super.key});

  @override
  ConsumerState<ActiveWorkoutPage> createState() => _ActiveWorkoutPageState();
}

class _ActiveWorkoutPageState extends ConsumerState<ActiveWorkoutPage> {
  bool _isFinishing = false;

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.workouts);
    }
  }

  Future<void> _addExercises() async {
    final ids = await context.push<List<String>>(AppRoutes.exercisePicker);
    if (ids == null || ids.isEmpty || !mounted) return;
    final catalog = {
      for (final e
          in ref.read(allExercisesProvider).value ?? const <Exercise>[])
        e.id: e,
    };
    final selected = ids
        .map((id) => catalog[id])
        .whereType<Exercise>()
        .toList();
    ref.read(activeSessionProvider.notifier).addExercises(selected);
  }

  Future<void> _removeExercise(SessionExercise exercise) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Retirer cet exercice ?',
      message:
          '« ${exercise.name} » et ses séries seront retirés de la séance.',
      confirmLabel: 'Retirer',
      isDestructive: true,
    );
    if (confirmed && mounted) {
      ref.read(activeSessionProvider.notifier).removeExercise(exercise.id);
    }
  }

  Future<void> _cancel() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Abandonner la séance ?',
      message: 'Les séries saisies ne seront pas enregistrées.',
      confirmLabel: 'Abandonner',
      cancelLabel: 'Continuer',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(activeSessionProvider.notifier).cancel();
    if (mounted) context.go(AppRoutes.workouts);
  }

  Future<void> _finish(ActiveSession session) async {
    final messenger = ScaffoldMessenger.of(context);
    final completed = SessionLogic.completedSets(session);
    final total = SessionLogic.totalSets(session);

    if (completed == 0) {
      final abandon = await ConfirmDialog.show(
        context,
        title: 'Aucune série validée',
        message:
            "Cette séance ne sera pas enregistrée dans tes statistiques. "
            "Veux-tu l'abandonner ?",
        confirmLabel: 'Abandonner',
        cancelLabel: 'Continuer',
        isDestructive: true,
      );
      if (abandon && mounted) {
        await ref.read(activeSessionProvider.notifier).cancel();
        if (mounted) context.go(AppRoutes.workouts);
      }
      return;
    }

    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Terminer la séance ?',
      message: '$completed série(s) validée(s) sur $total.',
      confirmLabel: 'Terminer',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isFinishing = true);
    try {
      final summary = await ref.read(activeSessionProvider.notifier).finish();
      if (!mounted) return;
      context.go(AppRoutes.workoutSummary, extra: summary);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isFinishing = false);
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error).message)),
      );
    }
  }

  void _toggleSet(SessionExercise exercise, SetEntry set) {
    final ok = ref
        .read(activeSessionProvider.notifier)
        .toggleSet(exercise.id, set.id);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Renseigne au moins 1 répétition pour valider la série.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Vibration quand le repos arrive à zéro (application ouverte).
    ref.listen<AsyncValue<DateTime>>(tickProvider, (previous, next) {
      final end = ref.read(activeSessionProvider).value?.restEndsAt;
      final before = previous?.value;
      final after = next.value;
      if (end != null &&
          before != null &&
          after != null &&
          before.isBefore(end) &&
          !after.isBefore(end)) {
        HapticFeedback.heavyImpact();
      }
    });

    if (_isFinishing) return const Scaffold(body: LoadingView());

    final sessionAsync = ref.watch(activeSessionProvider);
    return sessionAsync.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(message: Failure.from(error).message),
      ),
      data: (session) =>
          session == null ? _buildNoSession() : _buildSession(session),
    );
  }

  Widget _buildNoSession() {
    return Scaffold(
      appBar: AppBar(title: const Text('Séance')),
      body: EmptyStateView(
        icon: Icons.fitness_center,
        title: 'Aucune séance en cours',
        actionLabel: 'Retour',
        onAction: () => context.go(AppRoutes.workouts),
      ),
    );
  }

  Widget _buildSession(ActiveSession session) {
    final notifier = ref.read(activeSessionProvider.notifier);
    final count = session.exercises.length;
    final index = count == 0
        ? 0
        : (session.currentExerciseIndex < count
              ? session.currentExerciseIndex
              : count - 1);
    final exercise = count == 0 ? null : session.exercises[index];
    final paused = session.status == SessionStatus.paused;

    return Scaffold(
      appBar: AppBar(
        title: Text(session.name, overflow: TextOverflow.ellipsis),
        leading: BackButton(onPressed: _leave),
        actions: [
          IconButton(
            tooltip: paused ? 'Reprendre la séance' : 'Mettre en pause',
            icon: Icon(paused ? Icons.play_arrow : Icons.pause),
            onPressed: paused ? notifier.resume : notifier.pause,
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'add':
                  _addExercises();
                case 'remove':
                  if (exercise != null) _removeExercise(exercise);
                case 'cancel':
                  _cancel();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'add',
                child: Text('Ajouter un exercice'),
              ),
              if (exercise != null)
                const PopupMenuItem(
                  value: 'remove',
                  child: Text('Retirer cet exercice'),
                ),
              const PopupMenuItem(
                value: 'cancel',
                child: Text('Abandonner la séance'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _Clock(session: session),
          if (paused) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    const Icon(Icons.pause_circle_outline),
                    const SizedBox(width: AppSpacing.md),
                    const Expanded(
                      child: Text(
                        'Séance en pause : le chronomètre est arrêté.',
                        style: AppTextStyles.body,
                      ),
                    ),
                    TextButton(
                      onPressed: notifier.resume,
                      child: const Text('Reprendre'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (exercise == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: EmptyStateView(
                  icon: Icons.fitness_center,
                  title: 'Aucun exercice',
                  message: 'Ajoute un exercice depuis la bibliothèque.',
                  actionLabel: 'Ajouter un exercice',
                  onAction: _addExercises,
                ),
              ),
            )
          else
            ..._exerciseSection(session, exercise, index),
          const SizedBox(height: AppSpacing.md),
          RestTimerCard(session: session),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: PrimaryButton(
            label: 'Terminer la séance',
            onPressed: () => _finish(session),
          ),
        ),
      ),
    );
  }

  List<Widget> _exerciseSection(
    ActiveSession session,
    SessionExercise exercise,
    int index,
  ) {
    final notifier = ref.read(activeSessionProvider.notifier);
    final count = session.exercises.length;

    return [
      Row(
        children: [
          IconButton(
            tooltip: 'Exercice précédent',
            icon: const Icon(Icons.chevron_left),
            onPressed: index > 0
                ? () => notifier.goToExercise(index - 1)
                : null,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'Exercice ${index + 1} sur $count',
                  style: AppTextStyles.caption,
                ),
                Text(
                  exercise.name,
                  style: AppTextStyles.title,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Exercice suivant',
            icon: const Icon(Icons.chevron_right),
            onPressed: index < count - 1
                ? () => notifier.goToExercise(index + 1)
                : null,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: [
              const Row(
                children: [
                  SizedBox(
                    width: 36,
                    child: Text('Série', style: AppTextStyles.caption),
                  ),
                  Expanded(
                    child: Center(
                      child: Text('Poids (kg)', style: AppTextStyles.caption),
                    ),
                  ),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Center(
                      child: Text('Reps', style: AppTextStyles.caption),
                    ),
                  ),
                  SizedBox(width: AppSpacing.sm),
                  SizedBox(width: 48),
                ],
              ),
              for (var i = 0; i < exercise.sets.length; i++)
                SetRow(
                  key: ValueKey(exercise.sets[i].id),
                  number: i + 1,
                  set: exercise.sets[i],
                  onChanged: ({weightKg, reps}) => notifier.updateSet(
                    exercise.id,
                    exercise.sets[i].id,
                    weightKg: weightKg,
                    reps: reps,
                  ),
                  onToggle: () => _toggleSet(exercise, exercise.sets[i]),
                ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => notifier.addSet(exercise.id),
                      child: const Text('Ajouter une série'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: exercise.sets.length > 1
                          ? () => notifier.removeLastSet(exercise.id)
                          : null,
                      child: const Text('Retirer la dernière'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Volume validé : '
                '${Formatters.volume(SessionLogic.exerciseVolume(exercise))}',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
      ),
    ];
  }
}

/// Chronomètre : seul ce widget se rafraîchit chaque seconde.
class _Clock extends ConsumerWidget {
  const _Clock({required this.session});

  final ActiveSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(tickProvider).value ?? DateTime.now();
    final elapsed = SessionLogic.elapsed(session, now);

    return Column(
      children: [
        Center(
          child: Text(
            Formatters.clock(elapsed),
            style: AppTextStyles.headline.copyWith(
              fontSize: 40,
              color: AppColors.primary,
            ),
          ),
        ),
        Text(
          '${SessionLogic.completedSets(session)} / '
          '${SessionLogic.totalSets(session)} séries validées',
          style: AppTextStyles.caption,
        ),
      ],
    );
  }
}
