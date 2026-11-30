import '../entities/body_measurement.dart';

abstract interface class MeasurementRepository {
  /// Mesures de la plus récente à la plus ancienne.
  Stream<List<BodyMeasurement>> watchMeasurements(String uid);

  Future<void> addMeasurement({
    required String uid,
    required MeasurementDraft draft,
  });

  Future<void> updateMeasurement({
    required String uid,
    required String measurementId,
    required MeasurementDraft draft,
  });

  Future<void> deleteMeasurement({
    required String uid,
    required String measurementId,
  });
}
