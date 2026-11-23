import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../core/errors/failure.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../domain/plan_logic.dart';
import '../providers/workout_plan_providers.dart';
import '../widgets/plan_card.dart';
import '../../domain/entities/workout_plan.dart';

import '../../../active_workout/presentation/providers/active_workout_providers.dart';
import '../../../active_workout/presentation/widgets/start_session_helpers.dart';

class WorkoutsHomePage extends ConsumerWidget {
  const WorkoutsHomePage({super.key});

  Future<void> _startFree(BuildContext context, WidgetRef ref) async {
    if (await offerResumeIfActive(context, ref)) return;
    try {
      await ref.read(activeSessionProvider.notifier).startFree();
      if (context.mounted) context.push(AppRoutes.activeWorkout);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(Failure.from(error).message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(plansProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Workout')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text("Bibliothèque d'exercices"),
              subtitle: const Text('Parcourir, rechercher, mettre en favori'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.exercises),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: ListTile(
              leading: const Icon(Icons.play_circle_outline),
              title: const Text('Séance libre'),
              subtitle: const Text(
                'Sans programme : ajoute les exercices en route',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _startFree(context, ref),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: 'Mes programmes',
            actionLabel: 'Nouveau',
            onAction: () => context.push(AppRoutes.planNew),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...plansAsync.when(
            loading: () => const [SizedBox(height: 120, child: LoadingView())],
            error: (error, _) => [
              SizedBox(
                height: 220,
                child: ErrorView(
                  message: Failure.from(error).message,
                  onRetry: () => ref.invalidate(plansProvider),
                ),
              ),
            ],
            data: (plans) => _planWidgets(context, plans),
          ),
        ],
      ),
    );
  }

  List<Widget> _planWidgets(BuildContext context, List<WorkoutPlan> plans) {
    final sorted = PlanLogic.sortForDisplay(plans);
    final active = sorted.where((p) => p.isActive).toList();
    final archived = sorted.where((p) => !p.isActive).toList();

    if (sorted.isEmpty) {
      return [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: EmptyStateView(
              icon: Icons.event_note,
              title: 'Aucun programme',
              message: 'Crée un programme pour organiser tes séances.',
              actionLabel: 'Créer un programme',
              onAction: () => context.push(AppRoutes.planNew),
            ),
          ),
        ),
      ];
    }

    return [
      for (final plan in active) ...[
        PlanCard(
          plan: plan,
          onTap: () => context.push(AppRoutes.planDetail(plan.id)),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      if (archived.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.md),
        const SectionHeader(title: 'Archivés'),
        const SizedBox(height: AppSpacing.sm),
        for (final plan in archived) ...[
          PlanCard(
            plan: plan,
            onTap: () => context.push(AppRoutes.planDetail(plan.id)),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    ];
  }
}
