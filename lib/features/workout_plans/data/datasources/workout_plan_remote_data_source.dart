import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/firestore_guard.dart';
import '../../domain/entities/workout_plan.dart';

class WorkoutPlanRemoteDataSource {
  WorkoutPlanRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _writeTimeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> _plans(String uid) => _firestore
      .collection(FirebaseConstants.users)
      .doc(uid)
      .collection(FirebaseConstants.workoutPlans);

  CollectionReference<Map<String, dynamic>> _planExercises(
    String uid,
    String planId,
  ) => _plans(uid).doc(planId).collection(FirebaseConstants.planExercises);

  Stream<List<WorkoutPlan>> watchPlans(String uid) {
    return _plans(uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_toPlan).toList());
  }

  Stream<List<PlanExercise>> watchPlanExercises(String uid, String planId) {
    return _planExercises(uid, planId)
        .orderBy('order')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_toPlanExercise).toList());
  }

  Future<void> createPlan({
    required String uid,
    required PlanDraft draft,
    required List<PlanExercise> exercises,
  }) {
    return guardFirestore(() {
      final planRef = _plans(uid).doc();
      final batch = _firestore.batch();
      batch.set(planRef, {
        ..._draftToMap(draft),
        'isActive': true,
        'exerciseCount': exercises.length,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      for (final exercise in exercises) {
        batch.set(
          planRef.collection(FirebaseConstants.planExercises).doc(),
          _exerciseToMap(exercise),
        );
      }
      return batch.commit();
    }, writeTimeout: _writeTimeout);
  }

  Future<void> updatePlan({
    required String uid,
    required String planId,
    required PlanDraft draft,
    required List<PlanExercise> exercises,
    required Set<String> removedExerciseIds,
  }) {
    return guardFirestore(() {
      final planRef = _plans(uid).doc(planId);
      final exercisesRef = _planExercises(uid, planId);
      final batch = _firestore.batch();
      batch.update(planRef, {
        ..._draftToMap(draft),
        'exerciseCount': exercises.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      for (final id in removedExerciseIds) {
        batch.delete(exercisesRef.doc(id));
      }
      for (final exercise in exercises) {
        final doc = exercise.id == null
            ? exercisesRef.doc()
            : exercisesRef.doc(exercise.id);
        batch.set(doc, _exerciseToMap(exercise));
      }
      return batch.commit();
    }, writeTimeout: _writeTimeout);
  }

  Future<void> setArchived({
    required String uid,
    required String planId,
    required bool archived,
  }) {
    return guardFirestore(
      () => _plans(uid).doc(planId).update({
        'isActive': !archived,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
      writeTimeout: _writeTimeout,
    );
  }

  Future<void> deletePlan({required String uid, required String planId}) {
    return guardFirestore(() async {
      final exercises = await _planExercises(uid, planId).get();
      final batch = _firestore.batch();
      for (final doc in exercises.docs) {
        batch.delete(doc.reference);
      }
      batch.delete(_plans(uid).doc(planId));
      await batch.commit();
    }, writeTimeout: _writeTimeout);
  }

  Map<String, dynamic> _draftToMap(PlanDraft d) => {
    'name': d.name,
    'description': d.description,
    'goalType': d.goalType.value,
  };

  Map<String, dynamic> _exerciseToMap(PlanExercise e) => {
    'exerciseId': e.exerciseId,
    'order': e.order,
    'targetSets': e.targetSets,
    'targetReps': e.targetReps,
    'restSeconds': e.restSeconds,
    'notes': e.notes,
  };

  WorkoutPlan _toPlan(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    return WorkoutPlan(
      id: doc.id,
      name: (d['name'] as String?) ?? 'Programme',
      description: d['description'] as String?,
      goalType: GoalType.fromValue(d['goalType'] as String?),
      isActive: (d['isActive'] as bool?) ?? true,
      exerciseCount: (d['exerciseCount'] as num?)?.toInt() ?? 0,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  PlanExercise _toPlanExercise(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    return PlanExercise(
      id: doc.id,
      exerciseId: (d['exerciseId'] as String?) ?? '',
      order: (d['order'] as num?)?.toInt() ?? 0,
      targetSets: (d['targetSets'] as num?)?.toInt() ?? 3,
      targetReps: (d['targetReps'] as num?)?.toInt() ?? 10,
      restSeconds: (d['restSeconds'] as num?)?.toInt() ?? 90,
      notes: d['notes'] as String?,
    );
  }
}
