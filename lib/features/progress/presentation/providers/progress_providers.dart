import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/providers/firebase_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/measurement_remote_data_source.dart';
import '../../data/repositories/measurement_repository_impl.dart';
import '../../domain/entities/body_measurement.dart';
import '../../domain/progress_logic.dart';
import '../../domain/repositories/measurement_repository.dart';

final measurementRepositoryProvider = Provider<MeasurementRepository>(
  (ref) => MeasurementRepositoryImpl(
    MeasurementRemoteDataSource(ref.watch(firestoreProvider)),
  ),
);

final measurementsProvider = StreamProvider<List<BodyMeasurement>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const <BodyMeasurement>[]);
  return ref.watch(measurementRepositoryProvider).watchMeasurements(user.uid);
});

/// Dernier poids mesuré (null : aucune mesure de poids).
final latestWeightKgProvider = Provider<double?>((ref) {
  final measurements = ref.watch(measurementsProvider).value;
  if (measurements == null) return null;
  return ProgressLogic.latestValue(measurements, BodyMetric.weight);
});

/// Mesure et période affichées par le graphique.
class ProgressView {
  const ProgressView({
    this.metric = BodyMetric.weight,
    this.period = ProgressPeriod.days90,
  });

  final BodyMetric metric;
  final ProgressPeriod period;
}

class ProgressViewNotifier extends Notifier<ProgressView> {
  @override
  ProgressView build() => const ProgressView();

  void setMetric(BodyMetric metric) =>
      state = ProgressView(metric: metric, period: state.period);

  void setPeriod(ProgressPeriod period) =>
      state = ProgressView(metric: state.metric, period: period);
}

final progressViewProvider =
    NotifierProvider<ProgressViewNotifier, ProgressView>(
      ProgressViewNotifier.new,
    );

class MeasurementController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  MeasurementRepository get _repo => ref.read(measurementRepositoryProvider);

  Future<bool> add(MeasurementDraft draft) =>
      _run((uid) => _repo.addMeasurement(uid: uid, draft: draft));

  Future<bool> edit(String measurementId, MeasurementDraft draft) => _run(
    (uid) => _repo.updateMeasurement(
      uid: uid,
      measurementId: measurementId,
      draft: draft,
    ),
  );

  Future<bool> delete(String measurementId) => _run(
    (uid) => _repo.deleteMeasurement(uid: uid, measurementId: measurementId),
  );

  Future<bool> _run(Future<void> Function(String uid) action) async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      state = AsyncError(
        const AppException('Session expirée. Reconnecte-toi.'),
        StackTrace.current,
      );
      return false;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => action(user.uid));
    return !state.hasError;
  }
}

final measurementControllerProvider =
    AsyncNotifierProvider<MeasurementController, void>(
      MeasurementController.new,
    );
