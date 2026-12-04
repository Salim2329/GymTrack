import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../core/errors/failure.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../exercises/domain/entities/exercise_category.dart';
import '../../../exercises/domain/entities/exercise_filters.dart';
import '../../../exercises/presentation/providers/exercise_providers.dart';

/// Sélection d'exercices à ajouter à un programme. Retourne la liste des
/// identifiants choisis (dans l'ordre de sélection).
class ExercisePickerPage extends ConsumerStatefulWidget {
  const ExercisePickerPage({super.key, this.single = false});

  /// Un seul exercice : un toucher valide et ferme l'écran.
  final bool single;

  @override
  ConsumerState<ExercisePickerPage> createState() => _ExercisePickerPageState();
}

class _ExercisePickerPageState extends ConsumerState<ExercisePickerPage> {
  ExerciseFilters _filters = const ExerciseFilters();
  final List<String> _selected = [];

  void _toggle(String id, bool selected) {
    setState(() {
      if (selected) {
        _selected.add(id);
      } else {
        _selected.remove(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(categoriesProvider).value ?? const <ExerciseCategory>[];
    final categoryNames = {for (final c in categories) c.id: c.displayName};
    final exercises = ref.watch(allExercisesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.single ? 'Choisir un exercice' : 'Choisir des exercices',
        ),
        leading: BackButton(onPressed: () => context.pop()),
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
              onChanged: (v) =>
                  setState(() => _filters = _filters.copyWith(query: v)),
              decoration: const InputDecoration(
                hintText: 'Rechercher un exercice',
                prefixIcon: Icon(Icons.search),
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
                    selected: _filters.categoryId == null,
                    onSelected: (_) => setState(
                      () => _filters = _filters.copyWith(categoryId: null),
                    ),
                  ),
                ),
                for (final c in categories)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(c.displayName),
                      selected: _filters.categoryId == c.id,
                      onSelected: (_) => setState(
                        () => _filters = _filters.copyWith(categoryId: c.id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: exercises.when(
              loading: () => const LoadingView(),
              error: (error, _) =>
                  ErrorView(message: Failure.from(error).message),
              data: (all) {
                final shown = _filters.apply(all, const <String>{});
                if (shown.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.search_off,
                    title: 'Aucun exercice trouvé',
                    message:
                        'Essaie une autre recherche ou une autre catégorie.',
                  );
                }
                return ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, index) {
                    final exercise = shown[index];
                    if (widget.single) {
                      return ListTile(
                        title: Text(exercise.name),
                        subtitle: Text(
                          '${categoryNames[exercise.categoryId] ?? exercise.categoryId}'
                          ' · ${exercise.equipment.label}',
                        ),
                        onTap: () => context.pop(<String>[exercise.id]),
                      );
                    }
                    return CheckboxListTile(
                      value: _selected.contains(exercise.id),
                      onChanged: (v) => _toggle(exercise.id, v ?? false),
                      title: Text(exercise.name),
                      subtitle: Text(
                        '${categoryNames[exercise.categoryId] ?? exercise.categoryId}'
                        ' · ${exercise.equipment.label}',
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (!widget.single)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: PrimaryButton(
                  label: _selected.isEmpty
                      ? 'Sélectionne des exercices'
                      : 'Ajouter (${_selected.length})',
                  onPressed: _selected.isEmpty
                      ? null
                      : () => context.pop(List<String>.of(_selected)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
