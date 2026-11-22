import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/core/utils/formatters.dart';
import 'package:gymtrack/features/workout_plans/domain/entities/workout_plan.dart';
import 'package:gymtrack/features/workout_plans/domain/plan_logic.dart';

void main() {
  test('renumber attribue 1..n dans l\'ordre de la liste', () {
    final result = PlanLogic.renumber(const [
      PlanExercise(id: 'a', exerciseId: 'bench', order: 5),
      PlanExercise(id: 'b', exerciseId: 'squat', order: 1),
      PlanExercise(exerciseId: 'row', order: 9),
    ]);

    expect(result.map((e) => e.order), [1, 2, 3]);
    expect(result.map((e) => e.exerciseId), ['bench', 'squat', 'row']);
    expect(result.first.id, 'a');
  });

  test('removedIds : présents à l\'origine, absents maintenant', () {
    final removed = PlanLogic.removedIds(
      originalIds: ['a', 'b', 'c'],
      current: const [
        PlanExercise(id: 'a', exerciseId: 'x'),
        PlanExercise(exerciseId: 'nouveau'),
      ],
    );
    expect(removed, {'b', 'c'});
  });

  test('sortForDisplay : actifs d\'abord, puis plus récents', () {
    final now = DateTime(2026, 11, 20);
    final plans = [
      WorkoutPlan(
        id: 'archive',
        name: 'Archivé récent',
        goalType: GoalType.general,
        isActive: false,
        updatedAt: DateTime(2026, 11, 19),
      ),
      WorkoutPlan(
        id: 'ancien',
        name: 'Ancien',
        goalType: GoalType.general,
        updatedAt: DateTime(2026, 10, 1),
      ),
      WorkoutPlan(
        id: 'recent',
        name: 'Récent',
        goalType: GoalType.general,
        updatedAt: DateTime(2026, 11, 10),
      ),
      const WorkoutPlan(
        id: 'en-attente',
        name: 'Écriture en attente',
        goalType: GoalType.general,
      ),
    ];

    final sorted = PlanLogic.sortForDisplay(plans, now: now);
    expect(sorted.map((p) => p.id), [
      'en-attente',
      'recent',
      'ancien',
      'archive',
    ]);
  });

  test('copyWith peut effacer les notes', () {
    const item = PlanExercise(exerciseId: 'x', notes: 'lent');
    expect(item.copyWith(targetSets: 5).notes, 'lent');
    expect(item.copyWith(notes: null).notes, isNull);
  });

  test('restTime', () {
    expect(Formatters.restTime(0), '0 s');
    expect(Formatters.restTime(45), '45 s');
    expect(Formatters.restTime(60), '1 min');
    expect(Formatters.restTime(90), '1 min 30');
  });
}
