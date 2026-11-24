import 'workout_session_summary.dart';

/// Une page de résultats. [cursor] est opaque pour le domaine : il sert
/// uniquement à demander la page suivante.
class SessionsPage {
  const SessionsPage({required this.items, required this.hasMore, this.cursor});

  final List<WorkoutSessionSummary> items;
  final bool hasMore;
  final Object? cursor;
}
