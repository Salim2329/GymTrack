import '../entities/exercise.dart';
import '../entities/exercise_category.dart';

abstract interface class ExerciseRepository {
  Stream<List<ExerciseCategory>> watchCategories();

  /// Exercices du catalogue partagé (lecture seule).
  Stream<List<Exercise>> watchPredefinedExercises();

  /// Exercices personnalisés de l'utilisateur.
  Stream<List<Exercise>> watchCustomExercises(String uid);

  Stream<Set<String>> watchFavoriteIds(String uid);

  Future<void> setFavorite({
    required String uid,
    required String exerciseId,
    required bool isFavorite,
  });

  Future<void> createCustomExercise({
    required String uid,
    required ExerciseDraft draft,
  });

  Future<void> updateCustomExercise({
    required String exerciseId,
    required ExerciseDraft draft,
  });

  /// Supprime l'exercice et son éventuel favori.
  Future<void> deleteCustomExercise({
    required String uid,
    required String exerciseId,
  });
}
