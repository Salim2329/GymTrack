import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/providers/firebase_providers.dart';
import '../../../../core/utils/text_utils.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/exercise_remote_data_source.dart';
import '../../data/repositories/exercise_repository_impl.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/exercise_category.dart';
import '../../domain/entities/exercise_filters.dart';
import '../../domain/repositories/exercise_repository.dart';

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => ExerciseRepositoryImpl(
    ExerciseRemoteDataSource(ref.watch(firestoreProvider)),
  ),
);

final categoriesProvider = StreamProvider<List<ExerciseCategory>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const <ExerciseCategory>[]);
  return ref.watch(exerciseRepositoryProvider).watchCategories();
});

final predefinedExercisesProvider = StreamProvider<List<Exercise>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const <Exercise>[]);
  return ref.watch(exerciseRepositoryProvider).watchPredefinedExercises();
});

final customExercisesProvider = StreamProvider<List<Exercise>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const <Exercise>[]);
  return ref.watch(exerciseRepositoryProvider).watchCustomExercises(user.uid);
});

final favoriteIdsProvider = StreamProvider<Set<String>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const <String>{});
  return ref.watch(exerciseRepositoryProvider).watchFavoriteIds(user.uid);
});

/// Catalogue partagé + exercices personnalisés, triés par nom.
final allExercisesProvider = Provider<AsyncValue<List<Exercise>>>((ref) {
  final predefined = ref.watch(predefinedExercisesProvider);
  final custom = ref.watch(customExercisesProvider);

  final error = predefined.asError ?? custom.asError;
  if (error != null) return AsyncError(error.error, error.stackTrace);
  if (!predefined.hasValue || !custom.hasValue) return const AsyncLoading();

  final merged = [...predefined.requireValue, ...custom.requireValue]
    ..sort(
      (a, b) =>
          TextUtils.normalize(a.name).compareTo(TextUtils.normalize(b.name)),
    );
  return AsyncData(merged);
});

class ExerciseFiltersNotifier extends Notifier<ExerciseFilters> {
  @override
  ExerciseFilters build() => const ExerciseFilters();

  void setQuery(String query) => state = state.copyWith(query: query);
  void setCategory(String? id) => state = state.copyWith(categoryId: id);
  void setEquipment(Equipment? e) => state = state.copyWith(equipment: e);
  void setDifficulty(Difficulty? d) => state = state.copyWith(difficulty: d);
  void setFavoritesOnly(bool value) =>
      state = state.copyWith(favoritesOnly: value);

  /// Réinitialise équipement, difficulté et favoris (garde recherche et catégorie).
  void clearAdvancedFilters() =>
      state = ExerciseFilters(query: state.query, categoryId: state.categoryId);

  void resetAll() => state = const ExerciseFilters();
}

final exerciseFiltersProvider =
    NotifierProvider<ExerciseFiltersNotifier, ExerciseFilters>(
      ExerciseFiltersNotifier.new,
    );

final filteredExercisesProvider = Provider<AsyncValue<List<Exercise>>>((ref) {
  final filters = ref.watch(exerciseFiltersProvider);
  final favorites = ref.watch(favoriteIdsProvider).value ?? const <String>{};
  return ref
      .watch(allExercisesProvider)
      .whenData((all) => filters.apply(all, favorites));
});

class FavoriteActions {
  FavoriteActions(this._ref);

  final Ref _ref;

  Future<void> toggle(String exerciseId, {required bool isFavorite}) async {
    final user = _ref.read(currentUserProvider);
    if (user == null) return;
    await _ref
        .read(exerciseRepositoryProvider)
        .setFavorite(
          uid: user.uid,
          exerciseId: exerciseId,
          isFavorite: isFavorite,
        );
  }
}

final favoriteActionsProvider = Provider<FavoriteActions>(FavoriteActions.new);

/// Création, modification et suppression d'exercices personnalisés.
class ExerciseController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  ExerciseRepository get _repo => ref.read(exerciseRepositoryProvider);

  Future<bool> create(ExerciseDraft draft) =>
      _run((uid) => _repo.createCustomExercise(uid: uid, draft: draft));

  Future<bool> edit(String exerciseId, ExerciseDraft draft) => _run(
    (_) => _repo.updateCustomExercise(exerciseId: exerciseId, draft: draft),
  );

  Future<bool> delete(String exerciseId) => _run(
    (uid) => _repo.deleteCustomExercise(uid: uid, exerciseId: exerciseId),
  );

  Future<bool> _run(Future<void> Function(String uid) action) async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      state = AsyncError(
        const AppException('Session expirée. Reconnecte-toi.'),
        StackTrace.current,
      );
      return false;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => action(user.uid));
    return !state.hasError;
  }
}

final exerciseControllerProvider =
    AsyncNotifierProvider<ExerciseController, void>(ExerciseController.new);
