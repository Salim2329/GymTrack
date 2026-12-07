class ReminderSettings {
  const ReminderSettings({
    this.workoutEnabled = false,
    this.workoutMinutes = 18 * 60,
    this.workoutWeekdays = const {1, 3, 5},
    this.plannedLeadMinutes = 30,
    this.measurementEnabled = false,
    this.measurementWeekday = 1,
    this.measurementMinutes = 8 * 60,
  });

  final bool workoutEnabled;

  /// Heure du rappel, en minutes depuis minuit.
  final int workoutMinutes;

  /// Jours du rappel d'entraînement (1 = lundi … 7 = dimanche).
  final Set<int> workoutWeekdays;

  /// Délai (en minutes) avant une séance planifiée : 15, 30 ou 60.
  final int plannedLeadMinutes;

  final bool measurementEnabled;
  final int measurementWeekday;
  final int measurementMinutes;

  static const leadOptions = [15, 30, 60];

  ReminderSettings copyWith({
    bool? workoutEnabled,
    int? workoutMinutes,
    Set<int>? workoutWeekdays,
    int? plannedLeadMinutes,
    bool? measurementEnabled,
    int? measurementWeekday,
    int? measurementMinutes,
  }) {
    return ReminderSettings(
      workoutEnabled: workoutEnabled ?? this.workoutEnabled,
      workoutMinutes: workoutMinutes ?? this.workoutMinutes,
      workoutWeekdays: workoutWeekdays ?? this.workoutWeekdays,
      plannedLeadMinutes: plannedLeadMinutes ?? this.plannedLeadMinutes,
      measurementEnabled: measurementEnabled ?? this.measurementEnabled,
      measurementWeekday: measurementWeekday ?? this.measurementWeekday,
      measurementMinutes: measurementMinutes ?? this.measurementMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
    'workoutEnabled': workoutEnabled,
    'workoutMinutes': workoutMinutes,
    'workoutWeekdays': (workoutWeekdays.toList()..sort()),
    'plannedLeadMinutes': plannedLeadMinutes,
    'measurementEnabled': measurementEnabled,
    'measurementWeekday': measurementWeekday,
    'measurementMinutes': measurementMinutes,
  };

  /// Lecture tolérante : toute valeur absente ou invalide reprend son défaut.
  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    const defaults = ReminderSettings();

    int minutes(Object? v, int fallback) {
      final n = (v as num?)?.toInt();
      return (n == null || n < 0 || n > 1439) ? fallback : n;
    }

    int weekday(Object? v, int fallback) {
      final n = (v as num?)?.toInt();
      return (n == null || n < 1 || n > 7) ? fallback : n;
    }

    final days = <int>{
      for (final d in (json['workoutWeekdays'] as List? ?? const []))
        if (d is num && d >= 1 && d <= 7) d.toInt(),
    };
    final lead = (json['plannedLeadMinutes'] as num?)?.toInt();

    return ReminderSettings(
      workoutEnabled: (json['workoutEnabled'] as bool?) ?? false,
      workoutMinutes: minutes(json['workoutMinutes'], defaults.workoutMinutes),
      workoutWeekdays: days.isEmpty ? defaults.workoutWeekdays : days,
      plannedLeadMinutes: leadOptions.contains(lead)
          ? lead!
          : defaults.plannedLeadMinutes,
      measurementEnabled: (json['measurementEnabled'] as bool?) ?? false,
      measurementWeekday: weekday(
        json['measurementWeekday'],
        defaults.measurementWeekday,
      ),
      measurementMinutes: minutes(
        json['measurementMinutes'],
        defaults.measurementMinutes,
      ),
    );
  }
}
