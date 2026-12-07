import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/entities/planned_session.dart';

/// Convertit un document. Retourne null s'il est inexploitable.
PlannedSession? plannedSessionFromMap(String id, Map<String, dynamic> data) {
  final scheduledAt = (data['scheduledAt'] as Timestamp?)?.toDate();
  final planId = data['planId'] as String?;
  if (scheduledAt == null || planId == null) return null;

  return PlannedSession(
    id: id,
    planId: planId,
    planName: (data['planName'] as String?) ?? 'Séance',
    scheduledAt: scheduledAt,
    reminderEnabled: (data['reminderEnabled'] as bool?) ?? true,
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
  );
}
