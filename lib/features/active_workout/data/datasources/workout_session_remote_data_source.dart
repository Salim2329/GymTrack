import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/firestore_guard.dart';
import '../../domain/entities/active_session.dart';
import '../../domain/entities/session_summary.dart';
import '../../domain/session_logic.dart';

class WorkoutSessionRemoteDataSource {
  WorkoutSessionRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _writeTimeout = Duration(seconds: 10);

  DocumentReference<Map<String, dynamic>> _doc(String uid, String sessionId) =>
      _firestore
          .collection(FirebaseConstants.users)
          .doc(uid)
          .collection(FirebaseConstants.workoutSessions)
          .doc(sessionId);

  Future<void> recordStart({
    required String uid,
    required ActiveSession session,
  }) {
    return guardFirestore(
      () => _doc(uid, session.id).set({
        'planId': session.planId,
        'name': session.name,
        'status': SessionStatus.inProgress.value,
        'startedAt': Timestamp.fromDate(session.startedAt),
        'createdAt': Timestamp.fromDate(session.startedAt),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)),
    );
  }

  Future<void> recordCancelled({
    required String uid,
    required String sessionId,
  }) {
    return guardFirestore(
      () => _doc(uid, sessionId).set({
        'status': SessionStatus.cancelled.value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)),
    );
  }

  Future<void> saveCompleted({
    required String uid,
    required ActiveSession session,
    required SessionSummary summary,
  }) {
    return guardFirestore(() {
      final sessionRef = _doc(uid, session.id);
      final started = Timestamp.fromDate(summary.startedAt);
      final batch = _firestore.batch();

      batch.set(sessionRef, {
        'planId': session.planId,
        'name': session.name,
        'status': SessionStatus.completed.value,
        'startedAt': started,
        'finishedAt': Timestamp.fromDate(summary.finishedAt),
        'durationSeconds': summary.duration.inSeconds,
        'totalVolumeKg': summary.totalVolumeKg,
        'exerciseCount': session.exercises.length,
        'completedSets': summary.completedSets,
        'totalSets': summary.totalSets,
        'exerciseResults': [
          for (final r in SessionLogic.completedResults(session))
            {
              'exerciseId': r.exerciseId,
              'name': r.name,
              'categoryId': r.categoryId,
              'sets': [
                for (final s in r.sets)
                  {'weightKg': s.weightKg, 'reps': s.reps},
              ],
            },
        ],
        'notes': null,
        'createdAt': started,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      for (var i = 0; i < session.exercises.length; i++) {
        final exercise = session.exercises[i];
        final exerciseRef = sessionRef
            .collection(FirebaseConstants.sessionExercises)
            .doc(exercise.id);
        batch.set(exerciseRef, {
          'exerciseId': exercise.exerciseId,
          'exerciseNameSnapshot': exercise.name,
          'order': i + 1,
          'createdAt': started,
          'categoryId': exercise.categoryId,
        });

        for (var j = 0; j < exercise.sets.length; j++) {
          final set = exercise.sets[j];
          batch.set(
            exerciseRef.collection(FirebaseConstants.sessionSets).doc(set.id),
            {
              'setNumber': j + 1,
              'weightKg': set.weightKg,
              'reps': set.reps,
              'isCompleted': set.isCompleted,
              'completedAt': set.completedAt == null
                  ? null
                  : Timestamp.fromDate(set.completedAt!),
              'createdAt': started,
            },
          );
        }
      }
      return batch.commit();
    }, writeTimeout: _writeTimeout);
  }
}
