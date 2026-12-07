import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/planning/data/planned_session_mapper.dart';

void main() {
  final at = Timestamp.fromDate(DateTime(2026, 12, 5, 18));

  test('lit une séance planifiée', () {
    final planned = plannedSessionFromMap('x', {
      'planId': 'p1',
      'planName': 'Push Day',
      'scheduledAt': at,
      'reminderEnabled': false,
    })!;
    expect(planned.scheduledAt, DateTime(2026, 12, 5, 18));
    expect(planned.reminderEnabled, isFalse);
    expect(planned.planName, 'Push Day');
  });

  test('rappel activé par défaut, nom par défaut', () {
    final planned = plannedSessionFromMap('x', {
      'planId': 'p1',
      'scheduledAt': at,
    })!;
    expect(planned.reminderEnabled, isTrue);
    expect(planned.planName, 'Séance');
  });

  test('date ou programme manquant : document ignoré', () {
    expect(plannedSessionFromMap('x', {'planId': 'p1'}), isNull);
    expect(plannedSessionFromMap('x', {'scheduledAt': at}), isNull);
  });
}
