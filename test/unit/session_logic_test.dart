import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/core/utils/formatters.dart';
import 'package:gymtrack/features/active_workout/domain/entities/active_session.dart';
import 'package:gymtrack/features/active_workout/domain/session_logic.dart';

ActiveSession buildSession({
  SessionStatus status = SessionStatus.inProgress,
  DateTime? startedAt,
}) {
  return ActiveSession(
    id: 's1',
    name: 'Push',
    status: status,
    startedAt: startedAt ?? DateTime(2026, 11, 23, 10),
    exercises: const [
      SessionExercise(
        id: 'e1',
        exerciseId: 'bench',
        name: 'Développé couché',
        sets: [
          SetEntry(id: 'a', weightKg: 60, reps: 10, isCompleted: true),
          SetEntry(id: 'b', weightKg: 62.5, reps: 8, isCompleted: true),
          SetEntry(id: 'c', weightKg: 100, reps: 10), // non validée
        ],
      ),
      SessionExercise(
        id: 'e2',
        exerciseId: 'dips',
        name: 'Dips',
        sets: [SetEntry(id: 'd', weightKg: 0, reps: 12, isCompleted: true)],
      ),
    ],
  );
}

void main() {
  group('volumes', () {
    final session = buildSession();

    test('une série non validée vaut zéro', () {
      expect(SessionLogic.setVolume(session.exercises[0].sets[2]), 0);
    });

    test('volume d\'une série validée = poids × répétitions', () {
      expect(SessionLogic.setVolume(session.exercises[0].sets[1]), 500);
    });

    test('volume exercice et séance ne comptent que les séries validées', () {
      expect(SessionLogic.exerciseVolume(session.exercises[0]), 1100);
      expect(SessionLogic.exerciseVolume(session.exercises[1]), 0);
      expect(SessionLogic.sessionVolume(session), 1100);
    });

    test('comptage des séries', () {
      expect(SessionLogic.completedSets(session), 3);
      expect(SessionLogic.totalSets(session), 4);
    });
  });

  group('validation d\'une série', () {
    test('au moins 1 répétition et un poids >= 0', () {
      expect(
        SessionLogic.canValidate(const SetEntry(id: 'x', reps: 1)),
        isTrue,
      );
      expect(
        SessionLogic.canValidate(const SetEntry(id: 'x', reps: 0)),
        isFalse,
      );
      expect(
        SessionLogic.canValidate(
          const SetEntry(id: 'x', weightKg: -1, reps: 5),
        ),
        isFalse,
      );
    });
  });

  group('durée et pauses', () {
    final start = DateTime(2026, 11, 23, 10);

    test('temps écoulé sans pause', () {
      final session = buildSession(startedAt: start);
      expect(
        SessionLogic.elapsed(session, start.add(const Duration(minutes: 30))),
        const Duration(minutes: 30),
      );
    });

    test('le temps en pause ne compte pas', () {
      var session = buildSession(startedAt: start);
      session = SessionLogic.pause(
        session,
        start.add(const Duration(minutes: 10)),
      );
      // 20 minutes plus tard, toujours en pause : le chrono reste à 10 min.
      expect(
        SessionLogic.elapsed(session, start.add(const Duration(minutes: 30))),
        const Duration(minutes: 10),
      );

      session = SessionLogic.resume(
        session,
        start.add(const Duration(minutes: 30)),
      );
      expect(session.status, SessionStatus.inProgress);
      expect(session.pausedAt, isNull);
      // 5 minutes après la reprise : 10 + 5 = 15 minutes de temps actif.
      expect(
        SessionLogic.elapsed(session, start.add(const Duration(minutes: 35))),
        const Duration(minutes: 15),
      );
    });

    test('terminer pendant une pause exclut la pause', () {
      var session = buildSession(startedAt: start);
      session = SessionLogic.pause(
        session,
        start.add(const Duration(minutes: 20)),
      );
      final summary = SessionLogic.summarize(
        session,
        start.add(const Duration(minutes: 50)),
      );
      expect(summary.duration, const Duration(minutes: 20));
    });
  });

  group('transitions de statut', () {
    test('matrice des transitions autorisées', () {
      expect(
        SessionStatus.inProgress.canTransitionTo(SessionStatus.paused),
        isTrue,
      );
      expect(
        SessionStatus.paused.canTransitionTo(SessionStatus.inProgress),
        isTrue,
      );
      expect(
        SessionStatus.inProgress.canTransitionTo(SessionStatus.completed),
        isTrue,
      );
      expect(
        SessionStatus.paused.canTransitionTo(SessionStatus.cancelled),
        isTrue,
      );
      expect(
        SessionStatus.inProgress.canTransitionTo(SessionStatus.inProgress),
        isFalse,
      );
      expect(
        SessionStatus.completed.canTransitionTo(SessionStatus.inProgress),
        isFalse,
      );
      expect(
        SessionStatus.cancelled.canTransitionTo(SessionStatus.completed),
        isFalse,
      );
    });

    test('mettre en pause deux fois est refusé', () {
      final paused = SessionLogic.pause(
        buildSession(),
        DateTime(2026, 11, 23, 11),
      );
      expect(
        () => SessionLogic.pause(paused, DateTime(2026, 11, 23, 12)),
        throwsStateError,
      );
    });

    test('reprendre une séance non pausée est refusé', () {
      expect(
        () => SessionLogic.resume(buildSession(), DateTime(2026, 11, 23, 11)),
        throwsStateError,
      );
    });

    test('une séance terminée ou abandonnée ne peut plus être terminée', () {
      expect(
        () => SessionLogic.summarize(
          buildSession(status: SessionStatus.completed),
          DateTime(2026, 11, 23, 12),
        ),
        throwsStateError,
      );
      expect(
        () => SessionLogic.summarize(
          buildSession(status: SessionStatus.cancelled),
          DateTime(2026, 11, 23, 12),
        ),
        throwsStateError,
      );
    });
  });

  group('repos', () {
    final now = DateTime(2026, 11, 23, 10);

    test('pas de repos actif', () {
      expect(SessionLogic.restRemaining(buildSession(), now), isNull);
    });

    test('temps restant calculé depuis l\'heure de fin cible', () {
      final session = SessionLogic.startRest(buildSession(), 90, now);
      expect(
        SessionLogic.restRemaining(
          session,
          now.add(const Duration(seconds: 30)),
        ),
        const Duration(seconds: 60),
      );
      expect(
        SessionLogic.restRemaining(
          session,
          now.add(const Duration(minutes: 5)),
        ),
        Duration.zero,
      );
    });

    test('ajuster le repos de ±15 s', () {
      var session = SessionLogic.startRest(buildSession(), 60, now);
      session = SessionLogic.adjustRest(session, 15, now);
      expect(
        SessionLogic.restRemaining(session, now),
        const Duration(seconds: 75),
      );
      session = SessionLogic.adjustRest(session, -100, now);
      expect(session.restEndsAt, isNull);
    });
  });

  group('résumé', () {
    test('totaux et durée', () {
      final start = DateTime(2026, 11, 23, 10);
      final summary = SessionLogic.summarize(
        buildSession(startedAt: start),
        start.add(const Duration(minutes: 58)),
      );
      expect(summary.totalVolumeKg, 1100);
      expect(summary.completedSets, 3);
      expect(summary.totalSets, 4);
      expect(summary.duration, const Duration(minutes: 58));
      expect(summary.exercises.first.volumeKg, 1100);
      expect(summary.exercises.first.completedSets, 2);
    });
  });

  test('sérialisation JSON : aller-retour sans perte', () {
    var session = buildSession();
    session = SessionLogic.pause(session, DateTime(2026, 11, 23, 10, 15));
    session = SessionLogic.startRest(
      session,
      90,
      DateTime(2026, 11, 23, 10, 5),
    );

    final restored = ActiveSession.fromJson(session.toJson());

    expect(restored.id, session.id);
    expect(restored.status, SessionStatus.paused);
    expect(restored.startedAt, session.startedAt);
    expect(restored.pausedAt, session.pausedAt);
    expect(restored.restEndsAt, session.restEndsAt);
    expect(restored.exercises.length, 2);
    expect(
      SessionLogic.sessionVolume(restored),
      SessionLogic.sessionVolume(session),
    );
  });

  test('chronomètre et minuteur : formats', () {
    expect(
      Formatters.clock(const Duration(hours: 1, minutes: 5, seconds: 9)),
      '01:05:09',
    );
    expect(Formatters.clock(Duration.zero), '00:00:00');
    expect(Formatters.minutesSeconds(84), '01:24');
    expect(Formatters.minutesSeconds(-5), '00:00');
  });
  test(
    'completedResults : séries validées par exercice, catégorie comprise',
    () {
      final session = ActiveSession(
        id: 's',
        name: 'Test',
        status: SessionStatus.inProgress,
        startedAt: DateTime(2026, 11, 23),
        exercises: const [
          SessionExercise(
            id: 'e1',
            exerciseId: 'bench',
            name: 'Développé couché',
            categoryId: 'chest',
            sets: [
              SetEntry(id: 'a', weightKg: 60, reps: 10, isCompleted: true),
              SetEntry(id: 'b', weightKg: 100, reps: 5), // non validée
            ],
          ),
          SessionExercise(
            id: 'e2',
            exerciseId: 'dips',
            name: 'Dips',
            categoryId: 'triceps',
            sets: [SetEntry(id: 'c', reps: 12)], // aucune série validée
          ),
        ],
      );

      final results = SessionLogic.completedResults(session);

      expect(results, hasLength(1)); // Dips omis
      expect(results.first.exerciseId, 'bench');
      expect(results.first.categoryId, 'chest');
      expect(results.first.sets, [(weightKg: 60.0, reps: 10)]);
    },
  );

  test('les brouillons sans catégorie restent lisibles', () {
    final json = {
      'id': 'e',
      'exerciseId': 'x',
      'name': 'Ancien brouillon',
      'restSeconds': 90,
      'sets': <Map<String, dynamic>>[],
    };
    expect(SessionExercise.fromJson(json).categoryId, '');
  });
}
