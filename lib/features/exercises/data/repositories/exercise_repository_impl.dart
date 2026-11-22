import '../../domain/entities/exercise.dart';
import '../../domain/entities/exercise_category.dart';
import '../../domain/repositories/exercise_repository.dart';
import '../datasources/exercise_remote_data_source.dart';

class ExerciseRepositoryImpl implements ExerciseRepository {
  ExerciseRepositoryImpl(this._dataSource);

  final ExerciseRemoteDataSource _dataSource;

  @override
  Stream<List<ExerciseCategory>> watchCategories() =>
      _dataSource.watchCategories();

  @override
  Stream<List<Exercise>> watchPredefinedExercises() =>
      _dataSource.watchPredefinedExercises();

  @override
  Stream<List<Exercise>> watchCustomExercises(String uid) =>
      _dataSource.watchCustomExercises(uid);

  @override
  Stream<Set<String>> watchFavoriteIds(String uid) =>
      _dataSource.watchFavoriteIds(uid);

  @override
  Future<void> setFavorite({
    required String uid,
    required String exerciseId,
    required bool isFavorite,
  }) => _dataSource.setFavorite(
    uid: uid,
    exerciseId: exerciseId,
    isFavorite: isFavorite,
  );

  @override
  Future<void> createCustomExercise({
    required String uid,
    required ExerciseDraft draft,
  }) => _dataSource.createCustomExercise(uid: uid, draft: draft);

  @override
  Future<void> updateCustomExercise({
    required String exerciseId,
    required ExerciseDraft draft,
  }) => _dataSource.updateCustomExercise(exerciseId: exerciseId, draft: draft);

  @override
  Future<void> deleteCustomExercise({
    required String uid,
    required String exerciseId,
  }) => _dataSource.deleteCustomExercise(uid: uid, exerciseId: exerciseId);
}
