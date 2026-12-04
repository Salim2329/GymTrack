import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/firestore_guard.dart';
import '../../domain/entities/goal.dart';
import '../goal_mapper.dart';

class GoalRemoteDataSource {
  GoalRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _writeTimeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> _col(String uid) => _firestore
      .collection(FirebaseConstants.users)
      .doc(uid)
      .collection(FirebaseConstants.goals);

  Stream<List<Goal>> watchGoals(String uid) {
    return _col(uid).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => goalFromMap(doc.id, doc.data()))
          .whereType<Goal>()
          .toList(),
    );
  }

  Future<void> createGoal({required String uid, required GoalDraft draft}) {
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day);
    return guardFirestore(
      () => _col(uid).doc().set({
        'title': draft.title,
        'description': draft.description,
        'type': draft.type.value,
        'exerciseId': draft.exerciseId,
        'exerciseName': draft.exerciseName,
        'targetValue': draft.targetValue,
        'unit': draft.type.unit,
        'startDate': Timestamp.fromDate(startDate),
        'deadline': draft.deadline == null
            ? null
            : Timestamp.fromDate(draft.deadline!),
        'startValue': draft.startValue,
        'status': GoalStatus.inProgress.value,
        'completedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
      writeTimeout: _writeTimeout,
    );
  }

  Future<void> updateGoal({
    required String uid,
    required String goalId,
    required GoalDraft draft,
  }) {
    return guardFirestore(
      () => _col(uid).doc(goalId).update({
        'title': draft.title,
        'description': draft.description,
        'targetValue': draft.targetValue,
        'deadline': draft.deadline == null
            ? null
            : Timestamp.fromDate(draft.deadline!),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
      writeTimeout: _writeTimeout,
    );
  }

  Future<void> setStatus({
    required String uid,
    required String goalId,
    required GoalStatus status,
  }) {
    return guardFirestore(
      () => _col(uid).doc(goalId).update({
        'status': status.value,
        'completedAt': status == GoalStatus.completed
            ? FieldValue.serverTimestamp()
            : null,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  Future<void> deleteGoal({required String uid, required String goalId}) {
    return guardFirestore(
      () => _col(uid).doc(goalId).delete(),
      writeTimeout: _writeTimeout,
    );
  }
}
