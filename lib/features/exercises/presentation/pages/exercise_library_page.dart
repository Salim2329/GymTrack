import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../core/errors/failure.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../domain/entities/exercise_category.dart';
import '../providers/exercise_providers.dart';
import '../widgets/exercise_card.dart';
import '../widgets/exercise_filter_sheet.dart';

class ExerciseLibraryPage extends ConsumerStatefulWidget {
  const ExerciseLibraryPage({super.key});

  @override
  ConsumerState<ExerciseLibraryPage> createState() =>
      _ExerciseLibraryPageState();
}

class _ExerciseLibraryPageState extends ConsumerState<ExerciseLibraryPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(exerciseFiltersProvider).query,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(exerciseFiltersProvider.notifier).setQuery('');
  }

  void _resetAll() {
    _searchController.clear();
    ref.read(exerciseFiltersProvider.notifier).resetAll();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(exerciseFiltersProvider);
    final notifier = ref.read(exerciseFiltersProvider.notifier);
    final categories =
        ref.watch(categoriesProvider).value ?? const <ExerciseCategory>[];
    final categoriesById = {for (final c in categories) c.id: c};
    final exercises = ref.watch(filteredExercisesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exercices'),
        actions: [
          IconButton(
            tooltip: 'Filtres',
            icon: Badge(
              isLabelVisible: filters.activeFilterCount > 0,
              label: Text('${filters.activeFilterCount}'),
              child: const Icon(Icons.tune),
            ),
            onPressed: () => showExerciseFilterSheet(context),
          ),
          IconButton(
            tooltip: 'Créer un exercice',
            icon: const Icon(Icons.add),
            onPressed: () => context.push(AppRoutes.exerciseNew),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: notifier.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Rechercher un exercice',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: filters.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Effacer la recherche',
                        icon: const Icon(Icons.close),
                        onPressed: _clearSearch,
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: const Text('Tous'),
                    selected: filters.categoryId == null,
                    onSelected: (_) => notifier.setCategory(null),
                  ),
                ),
                for (final c in categories)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(c.displayName),
                      selected: filters.categoryId == c.id,
                      onSelected: (_) => notifier.setCategory(c.id),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: exercises.when(
              loading: () => const LoadingView(),
              error: (error, _) => ErrorView(
                message: Failure.from(error).message,
                onRetry: () {
                  ref.invalidate(predefinedExercisesProvider);
                  ref.invalidate(customExercisesProvider);
                },
              ),
              data: (list) {
                if (list.isEmpty) {
                  return filters.isActive
                      ? EmptyStateView(
                          icon: Icons.search_off,
                          title: 'Aucun exercice trouvé',
                          message:
                              'Essaie une autre recherche ou retire un filtre.',
                          actionLabel: 'Réinitialiser les filtres',
                          onAction: _resetAll,
                        )
                      : const EmptyStateView(
                          icon: Icons.fitness_center,
                          title: 'Aucun exercice disponible',
                          message:
                              "Le catalogue est vide pour l'instant. "
                              'Crée ton premier exercice avec le bouton +.',
                        );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: list.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final exercise = list[index];
                    return ExerciseCard(
                      exercise: exercise,
                      category: categoriesById[exercise.categoryId],
                      onTap: () =>
                          context.push(AppRoutes.exerciseDetail(exercise.id)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
