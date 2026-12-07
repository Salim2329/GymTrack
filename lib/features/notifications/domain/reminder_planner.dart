import '../../../core/utils/formatters.dart';
import '../../planning/domain/entities/planned_session.dart';
import 'entities/reminder_settings.dart';

class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  final int id;

  /// Heure locale de déclenchement.
  final DateTime at;
  final String title;
  final String body;
}

/// Calcule les rappels à programmer (sans aucune dépendance au système).
abstract final class ReminderPlanner {
  /// Les rappels récurrents sont programmés sur cette fenêtre glissante.
  static const horizonDays = 14;

  /// iOS ne garde que 64 notifications en attente.
  static const maxPending = 60;

  static List<ScheduledReminder> plan({
    required ReminderSettings settings,
    required List<PlannedSession> planned,
    required DateTime now,
    required bool trainedToday,
  }) {
    final items = <({DateTime at, String title, String body})>[];
    final today = DateTime(now.year, now.month, now.day);

    for (var k = 0; k < horizonDays; k++) {
      final day = DateTime(today.year, today.month, today.day + k);

      if (settings.workoutEnabled &&
          settings.workoutWeekdays.contains(day.weekday) &&
          !(k == 0 && trainedToday)) {
        final at = _at(day, settings.workoutMinutes);
        if (at.isAfter(now)) {
          items.add((
            at: at,
            title: 'C\'est l\'heure de t\'entraîner',
            body: 'Ouvre GymTrack pour démarrer ta séance.',
          ));
        }
      }

      if (settings.measurementEnabled &&
          day.weekday == settings.measurementWeekday) {
        final at = _at(day, settings.measurementMinutes);
        if (at.isAfter(now)) {
          items.add((
            at: at,
            title: 'Mesure corporelle',
            body: 'Note ton poids et tes mensurations pour suivre ta progression.',
          ));
        }
      }
    }

    for (final p in planned) {
      if (!p.reminderEnabled || !p.scheduledAt.isAfter(now)) continue;
      final at = p.scheduledAt.subtract(
        Duration(minutes: settings.plannedLeadMinutes),
      );
      if (!at.isAfter(now)) continue; // trop tard pour prévenir
      items.add((
        at: at,
        title: 'Séance prévue : ${p.planName}',
        body:
            'Elle commence à ${Formatters.time(p.scheduledAt)}. Bonne séance !',
      ));
    }

    items.sort((a, b) => a.at.compareTo(b.at));
    final capped = items.take(maxPending).toList();
    return [
      for (var i = 0; i < capped.length; i++)
        ScheduledReminder(
          id: i + 1,
          at: capped[i].at,
          title: capped[i].title,
          body: capped[i].body,
        ),
    ];
  }

  static DateTime _at(DateTime day, int minutes) =>
      DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);
}
