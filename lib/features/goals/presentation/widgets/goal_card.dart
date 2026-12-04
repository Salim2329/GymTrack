import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../domain/entities/goal.dart';
import 'goal_format.dart';

class GoalCard extends StatelessWidget {
  const GoalCard({
    super.key,
    required this.evaluation,
    required this.onTap,
    this.inPounds = false,
  });

  final GoalEvaluation evaluation;
  final VoidCallback onTap;
  final bool inPounds;

  @override
  Widget build(BuildContext context) {
    final goal = evaluation.goal;
    final progress = evaluation.progress;
    final status = GoalFormat.status(goal, progress);
    final percent = progress.percent;
    final inactive = goal.status == GoalStatus.cancelled;

    final subtitle = [
      goal.type.label,
      if (goal.exerciseName != null) goal.exerciseName!,
    ].join(' · ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      goal.title,
                      style: AppTextStyles.body,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (goal.status == GoalStatus.completed)
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.primary,
                      size: 20,
                      semanticLabel: 'Objectif atteint',
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(subtitle, style: AppTextStyles.caption),
              const SizedBox(height: AppSpacing.md),
              if (progress.fraction != null)
                LinearProgressIndicator(
                  value: inactive ? 0 : progress.fraction,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor: AppColors.divider,
                  color: AppColors.primary,
                ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      GoalFormat.progress(goal, progress, inPounds: inPounds),
                      style: AppTextStyles.caption,
                    ),
                  ),
                  if (percent != null)
                    Text(
                      '$percent %',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                ],
              ),
              if (progress.fraction == null)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    'Progression indisponible : ajoute une mesure de poids.',
                    style: AppTextStyles.caption,
                  ),
                ),
              if (status.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(status, style: AppTextStyles.caption),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
