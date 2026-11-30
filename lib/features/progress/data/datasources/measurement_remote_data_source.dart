import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/firestore_guard.dart';
import '../../domain/entities/body_measurement.dart';

class MeasurementRemoteDataSource {
  MeasurementRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _writeTimeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> _col(String uid) => _firestore
      .collection(FirebaseConstants.users)
      .doc(uid)
      .collection(FirebaseConstants.bodyMeasurements);

  Stream<List<BodyMeasurement>> watchMeasurements(String uid) {
    return _col(uid)
        .orderBy('recordedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(_toMeasurement)
              .whereType<BodyMeasurement>()
              .toList(),
        );
  }

  Future<void> addMeasurement({
    required String uid,
    required MeasurementDraft draft,
  }) {
    return guardFirestore(
      () => _col(uid)
          .doc()
          .set({..._fields(draft), 'createdAt': FieldValue.serverTimestamp()}),
      writeTimeout: _writeTimeout,
    );
  }

  Future<void> updateMeasurement({
    required String uid,
    required String measurementId,
    required MeasurementDraft draft,
  }) {
    return guardFirestore(
      () => _col(uid).doc(measurementId).update(_fields(draft)),
      writeTimeout: _writeTimeout,
    );
  }

  Future<void> deleteMeasurement({
    required String uid,
    required String measurementId,
  }) {
    return guardFirestore(
      () => _col(uid).doc(measurementId).delete(),
      writeTimeout: _writeTimeout,
    );
  }

  /// Une mesure non renseignée est écrite à null (jamais à zéro).
  Map<String, dynamic> _fields(MeasurementDraft draft) => {
    for (final metric in BodyMetric.values) metric.field: draft.values[metric],
    'recordedAt': Timestamp.fromDate(draft.recordedAt),
  };

  BodyMeasurement? _toMeasurement(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final recordedAt = (data['recordedAt'] as Timestamp?)?.toDate();
    if (recordedAt == null) return null;

    final values = <BodyMetric, double>{};
    for (final metric in BodyMetric.values) {
      final value = (data[metric.field] as num?)?.toDouble();
      if (value != null) values[metric] = value;
    }
    return BodyMeasurement(
      id: doc.id,
      recordedAt: recordedAt,
      values: values,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
