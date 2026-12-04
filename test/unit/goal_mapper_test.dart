import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/goals/data/goal_mapper.dart';
import 'package:gymtrack/features/goals/domain/entities/goal.dart';

void main() {
  final start = Timestamp.fromDate(DateTime(2026, 11, 1));

  test('lit un objectif complet', () {
    final goal = goalFromMap('g1', {
      'title': 'Développé 80 kg',
      'type': 'exercise_weight',
      'exerciseId': 'bench',
      'exerciseName': 'Développé couché',
      'targetValue': 80,
      'unit': 'kg',
      'startDate': start,
      'deadline': Timestamp.fromDate(DateTime(2027, 1, 31)),
      'status': 'in_progress',
    })!;

    expect(goal.type, GoalType.exerciseWeight);
    expect(goal.targetValue, 80.0);
    expect(goal.deadline, DateTime(2027, 1, 31));
    expect(goal.status, GoalStatus.inProgress);
    expect(goal.exerciseId, 'bench');
  });

  test('type inconnu, cible ou date manquante : document ignoré', () {
    expect(
      goalFromMap('x', {'type': 'autre', 'targetValue': 1, 'startDate': start}),
      isNull,
    );
    expect(goalFromMap('x', {'type': 'volume', 'startDate': start}), isNull);
    expect(goalFromMap('x', {'type': 'volume', 'targetValue': 1}), isNull);
  });

  test('statut inconnu : en cours par défaut', () {
    final goal = goalFromMap('x', {
      'type': 'volume',
      'targetValue': 5000,
      'startDate': start,
      'status': 'bizarre',
    })!;
    expect(goal.status, GoalStatus.inProgress);
    expect(goal.title, GoalType.volume.label);
  });
}
