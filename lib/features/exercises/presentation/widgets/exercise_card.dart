import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/exercise_category.dart';
import 'category_icons.dart';
import 'favorite_button.dart';

class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    required this.onTap,
    this.category,
  });

  final Exercise exercise;
  final ExerciseCategory? category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final categoryLabel = category?.displayName ?? exercise.categoryId;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.background,
                child: Icon(
                  CategoryIcons.of(category?.icon),
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            exercise.name,
                            style: AppTextStyles.body,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (exercise.isCustom) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            'Perso',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '$categoryLabel · ${exercise.equipment.label} · '
                      '${exercise.difficulty.label}',
                      style: AppTextStyles.caption,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              FavoriteButton(exerciseId: exercise.id),
            ],
          ),
        ),
      ),
    );
  }
}
