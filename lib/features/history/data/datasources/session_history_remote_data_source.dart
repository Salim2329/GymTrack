import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../domain/entities/workout_session_summary.dart';

class SessionHistoryRemoteDataSource {
  SessionHistoryRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  Stream<List<WorkoutSessionSummary>> watchCompletedSessions(String uid) {
    return _firestore
        .collection(FirebaseConstants.users)
        .doc(uid)
        .collection(FirebaseConstants.workoutSessions)
        .where('status', isEqualTo: 'completed')
        .snapshots()
        .map((snapshot) {
          final sessions = <WorkoutSessionSummary>[];
          for (final doc in snapshot.docs) {
            final data = doc.data();
            final startedAt = (data['startedAt'] as Timestamp?)?.toDate();
            if (startedAt == null) continue;
            sessions.add(
              WorkoutSessionSummary(
                id: doc.id,
                name: (data['name'] as String?) ?? 'Séance libre',
                startedAt: startedAt,
                durationSeconds:
                    (data['durationSeconds'] as num?)?.toInt() ?? 0,
                totalVolumeKg: (data['totalVolumeKg'] as num?)?.toDouble() ?? 0,
              ),
            );
          }
          sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
          return sessions;
        });
  }
}
