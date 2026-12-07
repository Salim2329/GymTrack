import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/firestore_guard.dart';
import '../../domain/entities/planned_session.dart';
import '../planned_session_mapper.dart';

class PlannedSessionRemoteDataSource {
  PlannedSessionRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _writeTimeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> _col(String uid) => _firestore
      .collection(FirebaseConstants.users)
      .doc(uid)
      .collection(FirebaseConstants.plannedSessions);

  Stream<List<PlannedSession>> watchPlannedSessions(String uid) {
    return _col(uid).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => plannedSessionFromMap(doc.id, doc.data()))
          .whereType<PlannedSession>()
          .toList();
      list.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      return list;
    });
  }

  Map<String, dynamic> _fields(PlannedSessionDraft d) => {
    'planId': d.planId,
    'planName': d.planName,
    'scheduledAt': Timestamp.fromDate(d.scheduledAt),
    'reminderEnabled': d.reminderEnabled,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  Future<void> createPlannedSession({
    required String uid,
    required PlannedSessionDraft draft,
  }) {
    return guardFirestore(
      () => _col(uid)
          .doc()
          .set({..._fields(draft), 'createdAt': FieldValue.serverTimestamp()}),
      writeTimeout: _writeTimeout,
    );
  }

  Future<void> updatePlannedSession({
    required String uid,
    required String plannedId,
    required PlannedSessionDraft draft,
  }) {
    return guardFirestore(
      () => _col(uid).doc(plannedId).update(_fields(draft)),
      writeTimeout: _writeTimeout,
    );
  }

  Future<void> deletePlannedSession({
    required String uid,
    required String plannedId,
  }) {
    return guardFirestore(
      () => _col(uid).doc(plannedId).delete(),
      writeTimeout: _writeTimeout,
    );
  }
}
