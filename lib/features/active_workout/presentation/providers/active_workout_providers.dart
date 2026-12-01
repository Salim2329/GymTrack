import 'dart:async';
import 'dart:convert';

import '../../../history/presentation/providers/history_providers.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/providers/firebase_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../exercises/domain/entities/exercise.dart';
import '../../../workout_plans/domain/entities/workout_plan.dart';
import '../../data/datasources/shared_prefs_active_session_store.dart';
import '../../data/datasources/workout_session_remote_data_source.dart';
import '../../data/repositories/workout_session_repository_impl.dart';
import '../../domain/entities/active_session.dart';
import '../../domain/entities/session_summary.dart';
import '../../domain/repositories/active_session_store.dart';
import '../../domain/repositories/workout_session_repository.dart';
import '../../domain/session_logic.dart';

const _uuid = Uuid();

final activeSessionStoreProvider = Provider<ActiveSessionStore>(
  (ref) => SharedPrefsActiveSessionStore(SharedPreferencesAsync()),
);

final workoutSessionRepositoryProvider = Provider<WorkoutSessionRepository>(
  (ref) => WorkoutSessionRepositoryImpl(
    WorkoutSessionRemoteDataSource(ref.watch(firestoreProvider)),
  ),
);

/// Un tick par seconde, uniquement tant qu'un widget l'écoute. Il ne sert
/// qu'à rafraîchir l'affichage : l'état réel repose sur des horodatages.
final tickProvider = StreamProvider.autoDispose<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
);

class ActiveSessionNotifier extends AsyncNotifier<ActiveSession?> {
  ActiveSessionStore get _store => ref.read(activeSessionStoreProvider);
  WorkoutSessionRepository get _repo =>
      ref.read(workoutSessionRepositoryProvider);

  /// Restaure le brouillon local de l'utilisateur connecté.
  @override
  Future<ActiveSession?> build() async {
    final user = ref.watch(currentUserProvider);
    if (user == null) return null;

    final raw = await ref.read(activeSessionStoreProvider).read(user.uid);
    if (raw == null) return null;
    try {
      final session = ActiveSession.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      return session.status.isActive ? session : null;
    } catch (error) {
      debugPrint('Brouillon de séance illisible : $error');
      return null;
    }
  }

  String _requireUid() {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null)
      throw const AppException('Session expirée. Reconnecte-toi.');
    return uid;
  }

  Future<void> _persist(String uid, ActiveSession session) async {
    try {
      await _store.write(uid, jsonEncode(session.toJson()));
    } catch (error) {
      debugPrint('Sauvegarde locale impossible : $error');
    }
  }

  // --- Démarrage ---------------------------------------------------------

  Future<void> startFromPlan({
    required WorkoutPlan plan,
    required List<PlanExercise> items,
    required Map<String, Exercise> catalog,
  }) async {
    final sorted = [...items]..sort((a, b) => a.order.compareTo(b.order));
    final exercises = <SessionExercise>[];
    for (final item in sorted) {
      final exercise = catalog[item.exerciseId];
      if (exercise == null) continue; // exercice supprimé du catalogue
      exercises.add(
        SessionExercise(
          id: _uuid.v4(),
          exerciseId: exercise.id,
          name: exercise.name,
          restSeconds: item.restSeconds,
          sets: [
            for (var i = 0; i < item.targetSets; i++)
              SetEntry(id: _uuid.v4(), reps: item.targetReps),
          ],
          categoryId: exercise.categoryId,
        ),
      );
    }
    if (exercises.isEmpty) {
      throw const AppException(
        'Ce programme ne contient aucun exercice disponible.',
      );
    }
    await _start(name: plan.name, planId: plan.id, exercises: exercises);
  }

  Future<void> startFree() => _start(name: 'Séance libre', exercises: const []);

  Future<void> _start({
    required String name,
    String? planId,
    required List<SessionExercise> exercises,
  }) async {
    final uid = _requireUid();
    if (state.value != null) {
      throw const AppException('Une séance est déjà en cours.');
    }
    final session = ActiveSession(
      id: _uuid.v4(),
      planId: planId,
      name: name,
      status: SessionStatus.inProgress,
      startedAt: DateTime.now(),
      exercises: exercises,
    );
    await _persist(uid, session);
    state = AsyncData(session);
    // Marqueur « in_progress » côté serveur : sans attendre la confirmation.
    unawaited(
      _repo.recordStart(uid: uid, session: session).catchError((Object e) {
        debugPrint('Début de séance non synchronisé : $e');
      }),
    );
  }

  // --- Modifications (toutes sauvegardées localement) ----------------------

  void _update(ActiveSession Function(ActiveSession s) change) {
    final current = state.value;
    final uid = ref.read(currentUserProvider)?.uid;
    if (current == null || uid == null) return;
    final next = change(current);
    state = AsyncData(next);
    unawaited(_persist(uid, next));
  }

  void _updateExercise(
    String exerciseId,
    SessionExercise Function(SessionExercise e) change,
  ) {
    _update(
      (s) => s.copyWith(
        exercises: [
          for (final e in s.exercises) e.id == exerciseId ? change(e) : e,
        ],
      ),
    );
  }

  void addExercises(List<Exercise> exercises) {
    if (exercises.isEmpty) return;
    _update(
      (s) => s.copyWith(
        currentExerciseIndex: s.exercises.length,
        exercises: [
          ...s.exercises,
          for (final e in exercises)
            SessionExercise(
              id: _uuid.v4(),
              exerciseId: e.id,
              name: e.name,
              sets: [
                for (var i = 0; i < 3; i++) SetEntry(id: _uuid.v4(), reps: 10),
              ],
              categoryId: e.categoryId,
            ),
        ],
      ),
    );
  }

  void removeExercise(String exerciseId) {
    _update((s) {
      final remaining = s.exercises.where((e) => e.id != exerciseId).toList();
      final maxIndex = remaining.isEmpty ? 0 : remaining.length - 1;
      final index = s.currentExerciseIndex > maxIndex
          ? maxIndex
          : s.currentExerciseIndex;
      return s.copyWith(exercises: remaining, currentExerciseIndex: index);
    });
  }

  void goToExercise(int index) {
    final session = state.value;
    if (session == null || index < 0 || index >= session.exercises.length)
      return;
    _update((s) => s.copyWith(currentExerciseIndex: index));
  }

  void updateSet(
    String exerciseId,
    String setId, {
    double? weightKg,
    int? reps,
  }) {
    _updateExercise(
      exerciseId,
      (e) => e.copyWith(
        sets: [
          for (final s in e.sets)
            s.id == setId ? s.copyWith(weightKg: weightKg, reps: reps) : s,
        ],
      ),
    );
  }

  /// Valide ou annule une série. Retourne false si la série est invalide.
  /// Valider une série lance le repos de l'exercice.
  bool toggleSet(String exerciseId, String setId) {
    final session = state.value;
    if (session == null) return false;
    final exercise = session.exercises
        .where((e) => e.id == exerciseId)
        .firstOrNull;
    final set = exercise?.sets.where((s) => s.id == setId).firstOrNull;
    if (exercise == null || set == null) return false;

    if (set.isCompleted) {
      _updateExercise(
        exerciseId,
        (e) => e.copyWith(
          sets: [
            for (final s in e.sets)
              s.id == setId
                  ? s.copyWith(isCompleted: false, completedAt: null)
                  : s,
          ],
        ),
      );
      return true;
    }

    if (!SessionLogic.canValidate(set)) return false;

    final now = DateTime.now();
    _update((s) {
      final updated = s.copyWith(
        exercises: [
          for (final e in s.exercises)
            e.id == exerciseId
                ? e.copyWith(
                    sets: [
                      for (final x in e.sets)
                        x.id == setId
                            ? x.copyWith(isCompleted: true, completedAt: now)
                            : x,
                    ],
                  )
                : e,
        ],
      );
      return exercise.restSeconds > 0
          ? SessionLogic.startRest(updated, exercise.restSeconds, now)
          : updated;
    });
    return true;
  }

  void addSet(String exerciseId) {
    _updateExercise(exerciseId, (e) {
      if (e.sets.length >= 20) return e;
      final last = e.sets.isEmpty ? null : e.sets.last;
      return e.copyWith(
        sets: [
          ...e.sets,
          SetEntry(
            id: _uuid.v4(),
            weightKg: last?.weightKg ?? 0,
            reps: last?.reps ?? 10,
          ),
        ],
      );
    });
  }

  void removeLastSet(String exerciseId) {
    _updateExercise(exerciseId, (e) {
      if (e.sets.length <= 1) return e;
      return e.copyWith(sets: e.sets.sublist(0, e.sets.length - 1));
    });
  }

  // --- Repos, pause --------------------------------------------------------

  void skipRest() => _update(SessionLogic.skipRest);

  void adjustRest(int deltaSeconds) =>
      _update((s) => SessionLogic.adjustRest(s, deltaSeconds, DateTime.now()));

  void pause() {
    if (state.value?.status != SessionStatus.inProgress) return;
    _update((s) => SessionLogic.pause(s, DateTime.now()));
  }

  void resume() {
    if (state.value?.status != SessionStatus.paused) return;
    _update((s) => SessionLogic.resume(s, DateTime.now()));
  }

  // --- Fin ------------------------------------------------------------------

  /// Termine la séance. En cas d'échec d'enregistrement, la séance et son
  /// brouillon restent intacts : l'utilisateur peut réessayer.
  Future<SessionSummary> finish() async {
    final session = state.value;
    final uid = _requireUid();
    if (session == null || !session.status.isActive) {
      throw const AppException('Aucune séance en cours.');
    }

    final summary = SessionLogic.summarize(session, DateTime.now());
    await _repo.saveCompleted(uid: uid, session: session, summary: summary);

    try {
      await _store.clear(uid);
    } catch (error) {
      debugPrint('Brouillon non supprimé : $error');
    }
    state = const AsyncData(null);
    ref.invalidate(historyListProvider); // l'historique se recharge
    return summary;
  }

  Future<void> cancel() async {
    final session = state.value;
    final uid = _requireUid();
    if (session == null) return;

    await _store.clear(uid);
    state = const AsyncData(null);
    unawaited(
      _repo.recordCancelled(uid: uid, sessionId: session.id).catchError((
        Object e,
      ) {
        debugPrint('Abandon non synchronisé : $e');
      }),
    );
  }
}

final activeSessionProvider =
    AsyncNotifierProvider<ActiveSessionNotifier, ActiveSession?>(
      ActiveSessionNotifier.new,
    );
