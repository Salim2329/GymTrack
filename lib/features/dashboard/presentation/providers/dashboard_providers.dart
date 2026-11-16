import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../history/presentation/providers/history_providers.dart';
import '../../domain/dashboard_stats.dart';

final dashboardStatsProvider = Provider<AsyncValue<DashboardStats>>((ref) {
  return ref
      .watch(completedSessionsProvider)
      .whenData(
        (sessions) =>
            DashboardStats.fromSessions(sessions, now: DateTime.now()),
      );
});
