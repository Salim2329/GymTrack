import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/firebase_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/session_history_remote_data_source.dart';
import '../../data/repositories/session_history_repository_impl.dart';
import '../../domain/entities/workout_session_summary.dart';
import '../../domain/repositories/session_history_repository.dart';

final sessionHistoryRepositoryProvider = Provider<SessionHistoryRepository>(
  (ref) => SessionHistoryRepositoryImpl(
    SessionHistoryRemoteDataSource(ref.watch(firestoreProvider)),
  ),
);

final completedSessionsProvider = StreamProvider<List<WorkoutSessionSummary>>((
  ref,
) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref
      .watch(sessionHistoryRepositoryProvider)
      .watchCompletedSessions(user.uid);
});
