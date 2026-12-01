import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/history/data/session_mapper.dart';

void main() {
  final started = Timestamp.fromDate(DateTime(2026, 11, 20, 10));

  test('lit le résumé des séries validées', () {
    final summary = sessionSummaryFromMap('s1', {
      'name': 'Push',
      'startedAt': started,
      'durationSeconds': 3600,
      'totalVolumeKg': 1100,
      'exerciseResults': [
        {
          'exerciseId': 'bench',
          'name': 'Développé couché',
          'categoryId': 'chest',
          'sets': [
            {'weightKg': 60, 'reps': 10},
            {'weightKg': 62.5, 'reps': 8},
          ],
        },
      ],
    })!;

    expect(summary.results, hasLength(1));
    expect(summary.results.first.categoryId, 'chest');
    expect(summary.results.first.sets.map((s) => s.weightKg), [60, 62.5]);
    expect(summary.results.first.volumeKg, 1100);
  });

  test('séance ancienne sans résumé : liste vide, sans erreur', () {
    final summary = sessionSummaryFromMap('old', {
      'name': 'Ancienne',
      'startedAt': started,
      'durationSeconds': 1800,
      'totalVolumeKg': 500,
    })!;
    expect(summary.results, isEmpty);
  });

  test('données incomplètes : valeurs par défaut, sans exception', () {
    final summary = sessionSummaryFromMap('x', {
      'startedAt': started,
      'exerciseResults': [
        {'exerciseId': 'e'},
        'pas une map',
        {
          'sets': [
            {'reps': 5},
            3,
          ],
        },
      ],
    })!;
    expect(summary.name, 'Séance libre');
    expect(summary.results, hasLength(2));
    expect(summary.results.first.sets, isEmpty);
    expect(summary.results.last.sets.single.weightKg, 0);
  });

  test('sans date de début : document ignoré', () {
    expect(sessionSummaryFromMap('x', {'name': 'Sans date'}), isNull);
  });
}
