import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/workout_session_summary.dart';

class SessionCard extends StatelessWidget {
  const SessionCard({
    super.key,
    required this.session,
    required this.onTap,
    this.inPounds = false,
  });

  final WorkoutSessionSummary session;
  final VoidCallback onTap;
  final bool inPounds;

  String? get _counts {
    final parts = <String>[];
    final exercises = session.exerciseCount;
    final sets = session.completedSets;
    if (exercises != null) {
      parts.add(exercises == 1 ? '1 exercice' : '$exercises exercices');
    }
    if (sets != null) {
      parts.add(sets == 1 ? '1 série' : '$sets séries');
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final counts = _counts;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.name,
                      style: AppTextStyles.body,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${Formatters.dateWithWeekday(session.startedAt)} · '
                      '${Formatters.duration(session.duration)}',
                      style: AppTextStyles.caption,
                    ),
                    if (counts != null)
                      Text(counts, style: AppTextStyles.caption),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                Formatters.volume(session.totalVolumeKg, inPounds: inPounds),
                style: AppTextStyles.body.copyWith(color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
