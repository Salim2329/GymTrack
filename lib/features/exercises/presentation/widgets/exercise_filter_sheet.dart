import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../domain/entities/exercise.dart';
import '../providers/exercise_providers.dart';

Future<void> showExerciseFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) => const _FilterSheet(),
  );
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(exerciseFiltersProvider);
    final notifier = ref.read(exerciseFiltersProvider.notifier);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Filtres', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.md),
            const Text('Équipement', style: AppTextStyles.caption),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                ChoiceChip(
                  label: const Text('Tous'),
                  selected: filters.equipment == null,
                  onSelected: (_) => notifier.setEquipment(null),
                ),
                for (final e in Equipment.values)
                  ChoiceChip(
                    label: Text(e.label),
                    selected: filters.equipment == e,
                    onSelected: (_) => notifier.setEquipment(e),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Text('Difficulté', style: AppTextStyles.caption),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                ChoiceChip(
                  label: const Text('Toutes'),
                  selected: filters.difficulty == null,
                  onSelected: (_) => notifier.setDifficulty(null),
                ),
                for (final d in Difficulty.values)
                  ChoiceChip(
                    label: Text(d.label),
                    selected: filters.difficulty == d,
                    onSelected: (_) => notifier.setDifficulty(d),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Favoris uniquement'),
              value: filters.favoritesOnly,
              onChanged: notifier.setFavoritesOnly,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Réinitialiser',
                    onPressed: notifier.clearAdvancedFilters,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PrimaryButton(
                    label: 'Terminer',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
