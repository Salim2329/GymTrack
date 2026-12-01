import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/entities/exercise_result.dart';
import '../domain/entities/workout_session_summary.dart';

/// Convertit un document de séance. Retourne null s'il est inexploitable.
WorkoutSessionSummary? sessionSummaryFromMap(
  String id,
  Map<String, dynamic> data,
) {
  final startedAt = (data['startedAt'] as Timestamp?)?.toDate();
  if (startedAt == null) return null;

  return WorkoutSessionSummary(
    id: id,
    name: (data['name'] as String?) ?? 'Séance libre',
    startedAt: startedAt,
    durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
    totalVolumeKg: (data['totalVolumeKg'] as num?)?.toDouble() ?? 0,
    planId: data['planId'] as String?,
    exerciseCount: (data['exerciseCount'] as num?)?.toInt(),
    completedSets: (data['completedSets'] as num?)?.toInt(),
    results: _results(data['exerciseResults']),
  );
}

List<ExerciseResult> _results(Object? raw) {
  if (raw is! List) return const [];
  final results = <ExerciseResult>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final sets = <SetResult>[];
    final rawSets = item['sets'];
    if (rawSets is List) {
      for (final set in rawSets) {
        if (set is! Map) continue;
        sets.add(
          SetResult(
            weightKg: (set['weightKg'] as num?)?.toDouble() ?? 0,
            reps: (set['reps'] as num?)?.toInt() ?? 0,
          ),
        );
      }
    }
    results.add(
      ExerciseResult(
        exerciseId: (item['exerciseId'] as String?) ?? '',
        name: (item['name'] as String?) ?? 'Exercice',
        categoryId: (item['categoryId'] as String?) ?? '',
        sets: sets,
      ),
    );
  }
  return results;
}
