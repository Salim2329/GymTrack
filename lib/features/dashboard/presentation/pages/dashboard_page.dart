import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/stat_card.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../history/domain/entities/workout_session_summary.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/dashboard_stats.dart';
import '../providers/dashboard_providers.dart';
import '../../../progress/presentation/providers/progress_providers.dart';
import '../../../goals/domain/entities/goal.dart';
import '../../../goals/presentation/providers/goal_providers.dart';
import '../../../goals/presentation/widgets/goal_card.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;
    final user = ref.watch(currentUserProvider);
    final stats = ref.watch(dashboardStatsProvider);
    final latestWeight = ref.watch(latestWeightKgProvider);
    final goals =
        ref.watch(goalEvaluationsProvider).value ?? const <GoalEvaluation>[];
    final rawName = profile?.displayName ?? user?.displayName ?? '';
    final name = rawName.trim().isEmpty ? 'athlète' : rawName.trim();
    final inPounds = profile?.weightUnit == WeightUnit.lb;

    return Scaffold(
      body: SafeArea(
        child: stats.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            message: Failure.from(error).message,
            onRetry: () => ref.invalidate(completedSessionsProvider),
          ),
          data: (data) => _DashboardContent(
            name: name,
            stats: data,
            profile: profile,
            inPounds: inPounds,
            weightKg: latestWeight ?? profile?.currentWeightKg,
            goals: goals,
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.name,
    required this.stats,
    required this.profile,
    required this.inPounds,
    required this.weightKg,
    required this.goals,
  });

  final String name;
  final DashboardStats stats;
  final UserProfile? profile;
  final bool inPounds;
  final double? weightKg;
  final List<GoalEvaluation> goals;

  @override
  Widget build(BuildContext context) {
    final weight = weightKg;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const Text('Bonjour', style: AppTextStyles.caption),
        Text(name, style: AppTextStyles.headline),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Démarrer une séance',
          icon: Icons.play_arrow,
          onPressed: () => context.go(AppRoutes.workouts),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: StatCard(
                value: '${stats.sessionsThisWeek}',
                label: 'Séances cette semaine',
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                value: '${stats.totalSessions}',
                label: 'Séances au total',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: StatCard(
                value: Formatters.duration(stats.durationThisWeek),
                label: 'Durée cette semaine',
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                value: Formatters.volume(
                  stats.volumeThisWeekKg,
                  inPounds: inPounds,
                ),
                label: 'Volume cette semaine',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        StatCard(
          value: weight == null
              ? '—'
              : Formatters.weight(weight, inPounds: inPounds),
          label: weight == null
              ? 'Poids actuel (ajoute une mesure dans Stats)'
              : 'Poids actuel',
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(
          title: 'Objectifs',
          actionLabel: 'Voir tout',
          onAction: () => context.push(AppRoutes.goals),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (goals.where((g) => g.goal.status == GoalStatus.inProgress).isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: EmptyStateView(
                icon: Icons.flag_outlined,
                title: 'Aucun objectif en cours',
                message: 'Fixe-toi un objectif : séances par semaine, poids, charge…',
                actionLabel: 'Créer un objectif',
                onAction: () => context.push(AppRoutes.goalNew),
              ),
            ),
          )
        else
          for (final e
              in goals
                  .where((g) => g.goal.status == GoalStatus.inProgress)
                  .take(3)) ...[
            GoalCard(
              evaluation: e,
              inPounds: inPounds,
              onTap: () => context.push(AppRoutes.goalEdit(e.goal.id)),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(title: 'Dernières séances'),
        const SizedBox(height: AppSpacing.sm),
        if (stats.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: EmptyStateView(
                icon: Icons.fitness_center,
                title: "Aucune séance pour l'instant",
                message: 'Termine ta première séance : tes statistiques apparaîtront ici.',
              ),
            ),
          )
        else
          for (final session in stats.recentSessions) ...[
            _SessionTile(session: session, inPounds: inPounds),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, required this.inPounds});

  final WorkoutSessionSummary session;
  final bool inPounds;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(session.name, style: AppTextStyles.body),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${Formatters.shortDate(session.startedAt)} · '
                    '${Formatters.duration(session.duration)}',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            Text(
              Formatters.volume(session.totalVolumeKg, inPounds: inPounds),
              style: AppTextStyles.body.copyWith(color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
