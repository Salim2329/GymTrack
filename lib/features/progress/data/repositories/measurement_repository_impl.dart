import '../../domain/entities/body_measurement.dart';
import '../../domain/repositories/measurement_repository.dart';
import '../datasources/measurement_remote_data_source.dart';

class MeasurementRepositoryImpl implements MeasurementRepository {
  MeasurementRepositoryImpl(this._dataSource);

  final MeasurementRemoteDataSource _dataSource;

  @override
  Stream<List<BodyMeasurement>> watchMeasurements(String uid) =>
      _dataSource.watchMeasurements(uid);

  @override
  Future<void> addMeasurement({
    required String uid,
    required MeasurementDraft draft,
  }) => _dataSource.addMeasurement(uid: uid, draft: draft);

  @override
  Future<void> updateMeasurement({
    required String uid,
    required String measurementId,
    required MeasurementDraft draft,
  }) => _dataSource.updateMeasurement(
    uid: uid,
    measurementId: measurementId,
    draft: draft,
  );

  @override
  Future<void> deleteMeasurement({
    required String uid,
    required String measurementId,
  }) => _dataSource.deleteMeasurement(uid: uid, measurementId: measurementId);
}
