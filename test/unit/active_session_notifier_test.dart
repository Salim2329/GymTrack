import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/active_workout/domain/entities/active_session.dart';
import 'package:gymtrack/features/active_workout/domain/session_logic.dart';
import 'package:gymtrack/features/active_workout/presentation/providers/active_workout_providers.dart';
import 'package:gymtrack/features/auth/domain/entities/app_user.dart';
import 'package:gymtrack/features/auth/presentation/providers/auth_providers.dart';
import 'package:gymtrack/features/exercises/domain/entities/exercise.dart';

import '../helpers/fakes.dart';

const bench = Exercise(
  id: 'bench',
  name: 'Développé couché',
  categoryId: 'chest',
  equipment: Equipment.barbell,
  difficulty: Difficulty.intermediate,
);

ProviderContainer makeContainer(
  InMemoryActiveSessionStore store,
  FakeWorkoutSessionRepository repo,
) {
  final container = ProviderContainer(
    overrides: [
      authStateProvider.overrideWith(
        (ref) => Stream.value(const AppUser(uid: 'u1')),
      ),
      activeSessionStoreProvider.overrideWithValue(store),
      workoutSessionRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<ActiveSessionNotifier> ready(ProviderContainer container) async {
  await container.read(authStateProvider.future);
  await container.read(activeSessionProvider.future);
  return container.read(activeSessionProvider.notifier);
}

ActiveSession? current(ProviderContainer c) =>
    c.read(activeSessionProvider).value;

void main() {
  late InMemoryActiveSessionStore store;
  late FakeWorkoutSessionRepository repo;
  late ProviderContainer container;

  setUp(() {
    store = InMemoryActiveSessionStore();
    repo = FakeWorkoutSessionRepository();
    container = makeContainer(store, repo);
  });

  test(
    'démarrer une séance libre : brouillon local et marqueur serveur',
    () async {
      final notifier = await ready(container);
      await notifier.startFree();

      final session = current(container)!;
      expect(session.name, 'Séance libre');
      expect(session.status, SessionStatus.inProgress);
      expect(session.exercises, isEmpty);
      expect(store.data['u1'], isNotNull);
      expect(repo.started, [session.id]);
    },
  );

  test('démarrer deux séances est refusé', () async {
    final notifier = await ready(container);
    await notifier.startFree();
    expect(notifier.startFree(), throwsA(anything));
  });

  test('valider une série exige au moins 1 répétition', () async {
    final notifier = await ready(container);
    await notifier.startFree();
    notifier.addExercises([bench]);

    final exercise = current(container)!.exercises.first;
    notifier.updateSet(
      exercise.id,
      exercise.sets.first.id,
      weightKg: 60,
      reps: 0,
    );
    expect(notifier.toggleSet(exercise.id, exercise.sets.first.id), isFalse);

    notifier.updateSet(exercise.id, exercise.sets.first.id, reps: 10);
    expect(notifier.toggleSet(exercise.id, exercise.sets.first.id), isTrue);

    final updated = current(container)!;
    expect(updated.exercises.first.sets.first.isCompleted, isTrue);
    expect(updated.restEndsAt, isNotNull); // le repos démarre à la validation
    expect(SessionLogic.sessionVolume(updated), 600);
  });

  test('annuler une série validée retire son volume', () async {
    final notifier = await ready(container);
    await notifier.startFree();
    notifier.addExercises([bench]);
    final exercise = current(container)!.exercises.first;
    final setId = exercise.sets.first.id;
    notifier.updateSet(exercise.id, setId, weightKg: 50, reps: 10);

    notifier.toggleSet(exercise.id, setId);
    expect(SessionLogic.sessionVolume(current(container)!), 500);

    notifier.toggleSet(exercise.id, setId);
    expect(SessionLogic.sessionVolume(current(container)!), 0);
  });

  test('pause puis reprise', () async {
    final notifier = await ready(container);
    await notifier.startFree();

    notifier.pause();
    expect(current(container)!.status, SessionStatus.paused);
    notifier.pause(); // sans effet
    expect(current(container)!.status, SessionStatus.paused);

    notifier.resume();
    expect(current(container)!.status, SessionStatus.inProgress);
  });

  test('terminer : enregistre, supprime le brouillon, vide l\'état', () async {
    final notifier = await ready(container);
    await notifier.startFree();
    notifier.addExercises([bench]);
    final exercise = current(container)!.exercises.first;
    notifier.updateSet(
      exercise.id,
      exercise.sets.first.id,
      weightKg: 40,
      reps: 12,
    );
    notifier.toggleSet(exercise.id, exercise.sets.first.id);

    final summary = await notifier.finish();

    expect(summary.totalVolumeKg, 480);
    expect(summary.completedSets, 1);
    expect(repo.saved, hasLength(1));
    expect(store.data['u1'], isNull);
    expect(current(container), isNull);
  });

  test(
    'échec d\'enregistrement : la séance et son brouillon restent',
    () async {
      final notifier = await ready(container);
      await notifier.startFree();
      repo.failSave = true;

      await expectLater(notifier.finish(), throwsA(anything));
      expect(current(container), isNotNull);
      expect(store.data['u1'], isNotNull);

      // Nouvelle tentative réussie.
      repo.failSave = false;
      await notifier.finish();
      expect(repo.saved, hasLength(1));
      expect(current(container), isNull);
    },
  );

  test('restauration après fermeture de l\'application', () async {
    final notifier = await ready(container);
    await notifier.startFree();
    notifier.addExercises([bench]);
    final original = current(container)!;
    await Future<void>.delayed(Duration.zero);

    // Nouveau conteneur = application relancée, avec le même stockage local.
    final relaunched = makeContainer(store, FakeWorkoutSessionRepository());
    await ready(relaunched);
    final restored = current(relaunched)!;

    expect(restored.id, original.id);
    expect(restored.exercises.length, 1);
    expect(restored.startedAt, original.startedAt);
  });

  test(
    'abandonner : brouillon supprimé et séance marquée abandonnée',
    () async {
      final notifier = await ready(container);
      await notifier.startFree();
      final id = current(container)!.id;

      await notifier.cancel();

      expect(current(container), isNull);
      expect(store.data['u1'], isNull);
      expect(repo.cancelled, [id]);
    },
  );
}
