import '../../../../core/utils/text_utils.dart';
import 'exercise.dart';

const _unset = Object();

class ExerciseFilters {
  const ExerciseFilters({
    this.query = '',
    this.categoryId,
    this.equipment,
    this.difficulty,
    this.favoritesOnly = false,
  });

  final String query;
  final String? categoryId;
  final Equipment? equipment;
  final Difficulty? difficulty;
  final bool favoritesOnly;

  /// Filtres de la feuille « Filtres » (hors recherche et catégorie).
  int get activeFilterCount =>
      (equipment != null ? 1 : 0) +
      (difficulty != null ? 1 : 0) +
      (favoritesOnly ? 1 : 0);

  bool get isActive =>
      query.trim().isNotEmpty || categoryId != null || activeFilterCount > 0;

  ExerciseFilters copyWith({
    String? query,
    Object? categoryId = _unset,
    Object? equipment = _unset,
    Object? difficulty = _unset,
    bool? favoritesOnly,
  }) {
    return ExerciseFilters(
      query: query ?? this.query,
      categoryId: identical(categoryId, _unset)
          ? this.categoryId
          : categoryId as String?,
      equipment: identical(equipment, _unset)
          ? this.equipment
          : equipment as Equipment?,
      difficulty: identical(difficulty, _unset)
          ? this.difficulty
          : difficulty as Difficulty?,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
    );
  }

  List<Exercise> apply(List<Exercise> exercises, Set<String> favoriteIds) {
    final q = TextUtils.normalize(query);
    return exercises.where((e) {
      if (categoryId != null && e.categoryId != categoryId) return false;
      if (equipment != null && e.equipment != equipment) return false;
      if (difficulty != null && e.difficulty != difficulty) return false;
      if (favoritesOnly && !favoriteIds.contains(e.id)) return false;
      if (q.isNotEmpty && !TextUtils.normalize(e.name).contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }
}
