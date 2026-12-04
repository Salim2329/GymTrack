import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/entities/goal.dart';

/// Convertit un document d'objectif. Retourne null s'il est inexploitable.
Goal? goalFromMap(String id, Map<String, dynamic> data) {
  final type = GoalType.fromValue(data['type'] as String?);
  final startDate = (data['startDate'] as Timestamp?)?.toDate();
  final target = (data['targetValue'] as num?)?.toDouble();
  if (type == null || startDate == null || target == null) return null;

  return Goal(
    id: id,
    title: (data['title'] as String?) ?? type.label,
    description: data['description'] as String?,
    type: type,
    exerciseId: data['exerciseId'] as String?,
    exerciseName: data['exerciseName'] as String?,
    targetValue: target,
    unit: (data['unit'] as String?) ?? type.unit,
    startDate: startDate,
    deadline: (data['deadline'] as Timestamp?)?.toDate(),
    startValue: (data['startValue'] as num?)?.toDouble(),
    status: GoalStatus.fromValue(data['status'] as String?),
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
  );
}
