import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/exercises/domain/entities/exercise.dart';
import 'package:gymtrack/features/exercises/domain/entities/exercise_filters.dart';

Exercise ex(
  String id,
  String name, {
  String categoryId = 'chest',
  Equipment equipment = Equipment.barbell,
  Difficulty difficulty = Difficulty.beginner,
}) => Exercise(
  id: id,
  name: name,
  categoryId: categoryId,
  equipment: equipment,
  difficulty: difficulty,
);

void main() {
  final exercises = [
    ex('bench', 'Développé couché', difficulty: Difficulty.intermediate),
    ex('push', 'Pompes', equipment: Equipment.bodyweight),
    ex('squat', 'Squat', categoryId: 'legs'),
  ];

  test('sans filtre : tout est retourné', () {
    expect(const ExerciseFilters().apply(exercises, {}), hasLength(3));
  });

  test('recherche sans tenir compte des accents ni de la casse', () {
    final result = const ExerciseFilters(query: 'DEVELOPPE')
        .apply(exercises, {});
    expect(result.map((e) => e.id), ['bench']);
  });

  test('filtre par catégorie, équipement et difficulté', () {
    expect(
      const ExerciseFilters(categoryId: 'legs')
          .apply(exercises, {})
          .map((e) => e.id),
      ['squat'],
    );
    expect(
      const ExerciseFilters(equipment: Equipment.bodyweight)
          .apply(exercises, {})
          .map((e) => e.id),
      ['push'],
    );
    expect(
      const ExerciseFilters(difficulty: Difficulty.intermediate)
          .apply(exercises, {})
          .map((e) => e.id),
      ['bench'],
    );
  });

  test('favoris uniquement', () {
    final result = const ExerciseFilters(favoritesOnly: true)
        .apply(exercises, {'squat'});
    expect(result.map((e) => e.id), ['squat']);
  });

  test('copyWith peut remettre un filtre à null', () {
    final filters = const ExerciseFilters(categoryId: 'legs')
        .copyWith(categoryId: null);
    expect(filters.categoryId, isNull);
  });

  test('activeFilterCount et isActive', () {
    const none = ExerciseFilters();
    expect(none.isActive, isFalse);

    final some = const ExerciseFilters(favoritesOnly: true)
        .copyWith(equipment: Equipment.cable);
    expect(some.activeFilterCount, 2);
    expect(some.isActive, isTrue);
  });
}
