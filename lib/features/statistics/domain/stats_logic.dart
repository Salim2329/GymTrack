import '../../../core/utils/text_utils.dart';
import '../../history/domain/entities/workout_session_summary.dart';
import '../../progress/domain/progress_logic.dart';

class OverviewStats {
  const OverviewStats({
    required this.totalSessions,
    required this.sessionsThisWeek,
    required this.sessionsThisMonth,
    required this.totalDuration,
    required this.averageDuration,
    required this.totalVolumeKg,
  });

  final int totalSessions;
  final int sessionsThisWeek;
  final int sessionsThisMonth;
  final Duration totalDuration;
  final Duration averageDuration;
  final double totalVolumeKg;
}

class WeekBucket {
  const WeekBucket({
    required this.start,
    required this.sessions,
    required this.volumeKg,
    required this.durationSeconds,
  });

  /// Lundi 00:00 de la semaine.
  final DateTime start;
  final int sessions;
  final double volumeKg;
  final int durationSeconds;
}

class ExerciseRef {
  const ExerciseRef({
    required this.id,
    required this.name,
    required this.sessionCount,
  });

  final String id;
  final String name;
  final int sessionCount;
}

class WeightRecord {
  const WeightRecord(this.weightKg, this.reps, this.date);

  final double weightKg;
  final int reps;
  final DateTime date;
}

class RepsAtWeight {
  const RepsAtWeight(this.weightKg, this.reps, this.date);

  final double weightKg;
  final int reps;
  final DateTime date;
}

class VolumeRecord {
  const VolumeRecord(this.volumeKg, this.date);

  final double volumeKg;
  final DateTime date;
}

/// Estimation (et non une charge réellement soulevée).
class Estimated1Rm {
  const Estimated1Rm({
    required this.valueKg,
    required this.fromWeightKg,
    required this.fromReps,
    required this.date,
  });

  final double valueKg;
  final double fromWeightKg;
  final int fromReps;
  final DateTime date;
}

class ExerciseRecords {
  const ExerciseRecords({
    required this.exerciseId,
    required this.name,
    this.maxWeight,
    this.bestRepsByWeight = const [],
    this.maxSessionVolume,
    this.estimated1Rm,
  });

  final String exerciseId;
  final String name;

  /// Charge maximale réellement enregistrée.
  final WeightRecord? maxWeight;

  /// Meilleur nombre de répétitions pour chaque charge, de la plus lourde
  /// à la plus légère.
  final List<RepsAtWeight> bestRepsByWeight;
  final VolumeRecord? maxSessionVolume;
  final Estimated1Rm? estimated1Rm;
}

abstract final class StatsLogic {
  /// Formule d'Epley : 1RM estimé = charge × (1 + répétitions / 30).
  static double epley(double weightKg, int reps) => weightKg * (1 + reps / 30);

  /// Epley n'est utilisée que de 1 à 12 répétitions (au-delà, l'estimation
  /// devient peu fiable).
  static const maxRepsForEstimate = 12;

  /// Lundi 00:00 de la semaine contenant [d].
  static DateTime weekStart(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - 1));

  static OverviewStats overview(
    List<WorkoutSessionSummary> sessions,
    DateTime now,
  ) {
    final weekFrom = weekStart(now);
    final monthFrom = DateTime(now.year, now.month);
    var seconds = 0;
    var volume = 0.0;
    var week = 0;
    var month = 0;
    for (final s in sessions) {
      seconds += s.durationSeconds;
      volume += s.totalVolumeKg;
      if (!s.startedAt.isBefore(weekFrom)) week++;
      if (!s.startedAt.isBefore(monthFrom)) month++;
    }
    return OverviewStats(
      totalSessions: sessions.length,
      sessionsThisWeek: week,
      sessionsThisMonth: month,
      totalDuration: Duration(seconds: seconds),
      averageDuration: sessions.isEmpty
          ? Duration.zero
          : Duration(seconds: seconds ~/ sessions.length),
      totalVolumeKg: volume,
    );
  }

  /// Les [weeks] dernières semaines (la semaine courante comprise), de la
  /// plus ancienne à la plus récente. Les semaines sans séance valent zéro.
  static List<WeekBucket> weeklyBuckets(
    List<WorkoutSessionSummary> sessions, {
    required int weeks,
    required DateTime now,
  }) {
    final current = weekStart(now);
    final starts = [
      for (var i = weeks - 1; i >= 0; i--)
        DateTime(current.year, current.month, current.day - 7 * i),
    ];
    final indexOf = {for (var i = 0; i < starts.length; i++) starts[i]: i};

    final counts = List<int>.filled(weeks, 0);
    final volumes = List<double>.filled(weeks, 0);
    final durations = List<int>.filled(weeks, 0);
    for (final s in sessions) {
      final i = indexOf[weekStart(s.startedAt)];
      if (i == null) continue;
      counts[i]++;
      volumes[i] += s.totalVolumeKg;
      durations[i] += s.durationSeconds;
    }
    return [
      for (var i = 0; i < weeks; i++)
        WeekBucket(
          start: starts[i],
          sessions: counts[i],
          volumeKg: volumes[i],
          durationSeconds: durations[i],
        ),
    ];
  }

  /// Moyenne de séances par semaine (semaines vides comprises).
  static double averagePerWeek(List<WeekBucket> buckets) {
    if (buckets.isEmpty) return 0;
    final total = buckets.fold(0, (sum, b) => sum + b.sessions);
    return total / buckets.length;
  }

  /// Séries validées par catégorie musculaire, depuis [since].
  static Map<String, int> muscleDistribution(
    List<WorkoutSessionSummary> sessions, {
    DateTime? since,
  }) {
    final counts = <String, int>{};
    for (final s in sessions) {
      if (since != null && s.startedAt.isBefore(since)) continue;
      for (final result in s.results) {
        if (result.categoryId.isEmpty) continue;
        counts[result.categoryId] =
            (counts[result.categoryId] ?? 0) + result.sets.length;
      }
    }
    return counts;
  }

  /// Exercices présents dans les résultats, du plus pratiqué au moins pratiqué.
  static List<ExerciseRef> exerciseOptions(
    List<WorkoutSessionSummary> sessions,
  ) {
    final counts = <String, int>{};
    final names = <String, String>{};
    final latest = <String, DateTime>{};
    for (final s in sessions) {
      for (final r in s.results) {
        if (r.exerciseId.isEmpty) continue;
        counts[r.exerciseId] = (counts[r.exerciseId] ?? 0) + 1;
        final seen = latest[r.exerciseId];
        if (seen == null || s.startedAt.isAfter(seen)) {
          latest[r.exerciseId] = s.startedAt;
          names[r.exerciseId] = r.name; // nom le plus récent
        }
      }
    }
    final list = [
      for (final e in counts.entries)
        ExerciseRef(id: e.key, name: names[e.key]!, sessionCount: e.value),
    ];
    list.sort((a, b) {
      final byCount = b.sessionCount.compareTo(a.sessionCount);
      return byCount != 0
          ? byCount
          : TextUtils.normalize(a.name).compareTo(TextUtils.normalize(b.name));
    });
    return list;
  }

  /// Charge maximale par séance pour un exercice, du plus ancien au plus récent.
  static List<MetricPoint> maxWeightSeries(
    List<WorkoutSessionSummary> sessions,
    String exerciseId,
  ) {
    final points = <MetricPoint>[];
    for (final s in sessions) {
      double? best;
      for (final r in s.results) {
        if (r.exerciseId != exerciseId) continue;
        for (final set in r.sets) {
          if (best == null || set.weightKg > best) best = set.weightKg;
        }
      }
      if (best != null) points.add(MetricPoint(s.startedAt, best));
    }
    points.sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  /// Records d'un exercice (null : exercice absent des résultats).
  static ExerciseRecords? recordsFor(
    List<WorkoutSessionSummary> sessions,
    String exerciseId,
  ) {
    // Ordre chronologique : à égalité, le record garde sa date la plus ancienne.
    final ordered = [...sessions]
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

    String? name;
    WeightRecord? maxWeight;
    VolumeRecord? maxVolume;
    Estimated1Rm? best1Rm;
    final bestReps = <double, RepsAtWeight>{};

    for (final s in ordered) {
      for (final r in s.results) {
        if (r.exerciseId != exerciseId) continue;
        name = r.name; // le plus récent l'emporte (ordre croissant)

        final volume = r.volumeKg;
        if (volume > 0 && (maxVolume == null || volume > maxVolume.volumeKg)) {
          maxVolume = VolumeRecord(volume, s.startedAt);
        }

        for (final set in r.sets) {
          final heavier =
              maxWeight == null ||
              set.weightKg > maxWeight.weightKg ||
              (set.weightKg == maxWeight.weightKg && set.reps > maxWeight.reps);
          if (heavier) {
            maxWeight = WeightRecord(set.weightKg, set.reps, s.startedAt);
          }

          final current = bestReps[set.weightKg];
          if (current == null || set.reps > current.reps) {
            bestReps[set.weightKg] = RepsAtWeight(
              set.weightKg,
              set.reps,
              s.startedAt,
            );
          }

          if (set.weightKg > 0 &&
              set.reps >= 1 &&
              set.reps <= maxRepsForEstimate) {
            final estimate = epley(set.weightKg, set.reps);
            if (best1Rm == null || estimate > best1Rm.valueKg) {
              best1Rm = Estimated1Rm(
                valueKg: estimate,
                fromWeightKg: set.weightKg,
                fromReps: set.reps,
                date: s.startedAt,
              );
            }
          }
        }
      }
    }

    if (name == null) return null;
    final byWeight = bestReps.values.toList()
      ..sort((a, b) => b.weightKg.compareTo(a.weightKg));
    return ExerciseRecords(
      exerciseId: exerciseId,
      name: name,
      maxWeight: maxWeight,
      bestRepsByWeight: byWeight,
      maxSessionVolume: maxVolume,
      estimated1Rm: best1Rm,
    );
  }

  /// Charge maximale de chaque exercice, triée par nom.
  static List<ExerciseRecords> allRecords(
    List<WorkoutSessionSummary> sessions,
  ) {
    final records = <ExerciseRecords>[
      for (final option in exerciseOptions(sessions))
        ?recordsFor(sessions, option.id),
    ];
    records.sort(
      (a, b) =>
          TextUtils.normalize(a.name).compareTo(TextUtils.normalize(b.name)),
    );
    return records;
  }
}
