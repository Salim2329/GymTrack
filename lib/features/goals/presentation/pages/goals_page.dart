import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../core/errors/failure.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/goal.dart';
import '../providers/goal_providers.dart';
import '../widgets/goal_card.dart';

class GoalsPage extends ConsumerWidget {
  const GoalsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evaluationsAsync = ref.watch(goalEvaluationsProvider);
    final inPounds =
        ref.watch(userProfileProvider).value?.weightUnit == WeightUnit.lb;

    List<Widget> section(String title, List<GoalEvaluation> items) =>
        items.isEmpty
        ? const []
        : [
            SectionHeader(title: title),
            const SizedBox(height: AppSpacing.sm),
            for (final e in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: GoalCard(
                  evaluation: e,
                  inPounds: inPounds,
                  onTap: () => context.push(AppRoutes.goalEdit(e.goal.id)),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
          ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Objectifs'),
        actions: [
          IconButton(
            tooltip: 'Nouvel objectif',
            icon: const Icon(Icons.add),
            onPressed: () => context.push(AppRoutes.goalNew),
          ),
        ],
      ),
      body: evaluationsAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: Failure.from(error).message,
          onRetry: () => ref.invalidate(goalsProvider),
        ),
        data: (evaluations) {
          if (evaluations.isEmpty) {
            return EmptyStateView(
              icon: Icons.flag_outlined,
              title: 'Aucun objectif',
              message:
                  'Fixe-toi un objectif : séances par semaine, poids cible, '
                  'charge sur un exercice, volume…',
              actionLabel: 'Créer un objectif',
              onAction: () => context.push(AppRoutes.goalNew),
            );
          }

          List<GoalEvaluation> byStatus(GoalStatus s) =>
              evaluations.where((e) => e.goal.status == s).toList();

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              ...section('En cours', byStatus(GoalStatus.inProgress)),
              ...section('Atteints', byStatus(GoalStatus.completed)),
              ...section('Annulés', byStatus(GoalStatus.cancelled)),
            ],
          );
        },
      ),
    );
  }
}
