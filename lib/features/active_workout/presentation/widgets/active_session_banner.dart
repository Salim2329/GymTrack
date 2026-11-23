import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/active_session.dart';
import '../../domain/session_logic.dart';
import '../providers/active_workout_providers.dart';

/// Barre « Séance en cours » affichée au-dessus de la navigation.
class ActiveSessionBanner extends ConsumerWidget {
  const ActiveSessionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(activeSessionProvider).value;
    if (session == null) return const SizedBox.shrink();

    final now = ref.watch(tickProvider).value ?? DateTime.now();
    final elapsed = SessionLogic.elapsed(session, now);
    final paused = session.status == SessionStatus.paused;

    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: () => context.push(AppRoutes.activeWorkout),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              const Icon(Icons.fitness_center, color: AppColors.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.name,
                      style: AppTextStyles.body,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${paused ? 'En pause' : 'Séance en cours'} · '
                      '${Formatters.clock(elapsed)}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              Text(
                'Reprendre',
                style: AppTextStyles.body.copyWith(color: AppColors.primary),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
