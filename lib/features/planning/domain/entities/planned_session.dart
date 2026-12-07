class PlannedSession {
  const PlannedSession({
    required this.id,
    required this.planId,
    required this.planName,
    required this.scheduledAt,
    this.reminderEnabled = true,
    this.createdAt,
  });

  final String id;
  final String planId;

  /// Nom du programme au moment de la planification.
  final String planName;
  final DateTime scheduledAt;
  final bool reminderEnabled;
  final DateTime? createdAt;
}

class PlannedSessionDraft {
  const PlannedSessionDraft({
    required this.planId,
    required this.planName,
    required this.scheduledAt,
    this.reminderEnabled = true,
  });

  final String planId;
  final String planName;
  final DateTime scheduledAt;
  final bool reminderEnabled;
}

enum PlannedStatus {
  upcoming('À venir'),
  done('Réalisée'),
  missed('Non réalisée');

  const PlannedStatus(this.label);
  final String label;
}
