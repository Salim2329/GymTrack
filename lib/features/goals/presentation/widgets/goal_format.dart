import '../../../../core/utils/formatters.dart';
import '../../domain/entities/goal.dart';

abstract final class GoalFormat {
  /// Valeur d'un objectif avec son unité (les poids suivent le profil).
  static String value(GoalType type, double v, {required bool inPounds}) {
    switch (type) {
      case GoalType.sessionsPerWeek:
      case GoalType.totalSessions:
        return '${v.round()} ${v.round() == 1 ? 'séance' : 'séances'}';
      case GoalType.exerciseReps:
        return '${v.round()} ${v.round() == 1 ? 'répétition' : 'répétitions'}';
      case GoalType.bodyWeight:
      case GoalType.exerciseWeight:
        return Formatters.weight(v, inPounds: inPounds);
      case GoalType.volume:
        return Formatters.volume(v, inPounds: inPounds);
    }
  }

  /// « 2 séances / 3 séances », « 62,5 kg / 80 kg », …
  static String progress(
    Goal goal,
    GoalProgress progress, {
    required bool inPounds,
  }) {
    final current = progress.current;
    if (current == null) {
      return 'Cible : ${value(goal.type, progress.target, inPounds: inPounds)}';
    }
    return '${value(goal.type, current, inPounds: inPounds)} / '
        '${value(goal.type, progress.target, inPounds: inPounds)}';
  }

  /// Ligne d'état en toutes lettres (jamais portée par la seule couleur).
  static String status(Goal goal, GoalProgress progress) {
    if (goal.status == GoalStatus.completed) return 'Objectif atteint';
    if (goal.status == GoalStatus.cancelled) return 'Annulé';
    if (goal.type.isRecurring && progress.reached)
      return 'Atteint cette semaine';
    if (progress.overdue) return 'Échéance dépassée';
    if (goal.deadline != null)
      return 'Échéance : ${Formatters.date(goal.deadline!)}';
    return '';
  }
}
