import 'package:cloud_firestore/cloud_firestore.dart';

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
  );
}
