import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/firestore_guard.dart';
import '../../domain/entities/history_filter.dart';
import '../../domain/entities/session_detail.dart';
import '../../domain/entities/sessions_page.dart';
import '../../domain/entities/workout_session_summary.dart';
import '../session_mapper.dart';

class SessionHistoryRemoteDataSource {
  SessionHistoryRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _deleteTimeout = Duration(seconds: 15);
  static const _deleteChunk = 400;

  CollectionReference<Map<String, dynamic>> _sessions(String uid) => _firestore
      .collection(FirebaseConstants.users)
      .doc(uid)
      .collection(FirebaseConstants.workoutSessions);

  Stream<List<WorkoutSessionSummary>> watchCompletedSessions(String uid) {
    return _sessions(uid)
        .where('status', isEqualTo: 'completed')
        .snapshots()
        .map((snapshot) {
          final sessions = snapshot.docs
              .map((doc) => sessionSummaryFromMap(doc.id, doc.data()))
              .whereType<WorkoutSessionSummary>()
              .toList();
          sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
          return sessions;
        });
  }

  Future<SessionsPage> fetchPage({
    required String uid,
    required HistoryFilter filter,
    required int pageSize,
    Object? cursor,
  }) {
    return guardFirestore(() async {
      Query<Map<String, dynamic>> query = _sessions(uid)
          .where('status', isEqualTo: 'completed');
      if (filter.planId != null) {
        query = query.where('planId', isEqualTo: filter.planId);
      }
      final start = filter.period.startDate(DateTime.now());
      if (start != null) {
        query = query.where(
          'startedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(start),
        );
      }
      query = query.orderBy('startedAt', descending: true).limit(pageSize + 1);
      if (cursor is DocumentSnapshot) {
        query = query.startAfterDocument(cursor);
      }

      final snapshot = await query.get();
      final docs = snapshot.docs;
      final hasMore = docs.length > pageSize;
      final pageDocs = hasMore ? docs.sublist(0, pageSize) : docs;

      return SessionsPage(
        items: pageDocs
            .map((doc) => sessionSummaryFromMap(doc.id, doc.data()))
            .whereType<WorkoutSessionSummary>()
            .toList(),
        hasMore: hasMore,
        cursor: pageDocs.isEmpty ? null : pageDocs.last,
      );
    });
  }

  Future<SessionDetail?> fetchDetail({
    required String uid,
    required String sessionId,
  }) {
    return guardFirestore(() async {
      final sessionRef = _sessions(uid).doc(sessionId);
      final doc = await sessionRef.get();
      final data = doc.data();
      if (data == null) return null;
      final summary = sessionSummaryFromMap(doc.id, data);
      if (summary == null) return null;

      final exerciseDocs = await sessionRef
          .collection(FirebaseConstants.sessionExercises)
          .orderBy('order')
          .get();

      final exercises = await Future.wait(
        exerciseDocs.docs.map((exerciseDoc) async {
          final setDocs = await exerciseDoc.reference
              .collection(FirebaseConstants.sessionSets)
              .orderBy('setNumber')
              .get();
          final d = exerciseDoc.data();
          return ExerciseDetail(
            name: (d['exerciseNameSnapshot'] as String?) ?? 'Exercice',
            order: (d['order'] as num?)?.toInt() ?? 0,
            sets: [
              for (final setDoc in setDocs.docs)
                SetDetail(
                  number: (setDoc.data()['setNumber'] as num?)?.toInt() ?? 0,
                  weightKg:
                      (setDoc.data()['weightKg'] as num?)?.toDouble() ?? 0,
                  reps: (setDoc.data()['reps'] as num?)?.toInt() ?? 0,
                  isCompleted: (setDoc.data()['isCompleted'] as bool?) ?? false,
                ),
            ],
          );
        }),
      );

      return SessionDetail(summary: summary, exercises: exercises);
    });
  }

  Future<void> deleteSession({required String uid, required String sessionId}) {
    return guardFirestore(() async {
      final sessionRef = _sessions(uid).doc(sessionId);
      final exerciseDocs = await sessionRef
          .collection(FirebaseConstants.sessionExercises)
          .get();

      final refs = <DocumentReference>[];
      for (final exerciseDoc in exerciseDocs.docs) {
        final setDocs = await exerciseDoc.reference
            .collection(FirebaseConstants.sessionSets)
            .get();
        refs.addAll(setDocs.docs.map((d) => d.reference));
        refs.add(exerciseDoc.reference);
      }

      // Les enfants d'abord, par lots ; le document de séance en dernier :
      // en cas d'échec en cours de route, la séance reste visible et on
      // peut relancer la suppression.
      for (var i = 0; i < refs.length; i += _deleteChunk) {
        final batch = _firestore.batch();
        for (final ref in refs.skip(i).take(_deleteChunk)) {
          batch.delete(ref);
        }
        await batch.commit();
      }
      await sessionRef.delete();
    }, writeTimeout: _deleteTimeout);
  }
}
