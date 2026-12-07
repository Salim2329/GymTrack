import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/empty_state_view.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../workout_plans/domain/entities/workout_plan.dart';
import '../../../workout_plans/presentation/providers/workout_plan_providers.dart';
import '../../domain/entities/history_filter.dart';
import '../../domain/entities/workout_session_summary.dart';
import '../providers/history_providers.dart';
import '../widgets/session_card.dart';
import '../../../planning/presentation/widgets/calendar_view.dart';

sealed class _Entry {}

class _HeaderEntry extends _Entry {
  _HeaderEntry(this.label);
  final String label;
}

class _SessionEntry extends _Entry {
  _SessionEntry(this.session);
  final WorkoutSessionSummary session;
}

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  /// Regroupe les séances par mois (la liste est déjà triée).
  List<_Entry> _buildEntries(List<WorkoutSessionSummary> sessions) {
    final entries = <_Entry>[];
    String? currentMonth;
    for (final session in sessions) {
      final month = Formatters.monthYear(session.startedAt);
      if (month != currentMonth) {
        entries.add(_HeaderEntry(month));
        currentMonth = month;
      }
      entries.add(_SessionEntry(session));
    }
    return entries;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(historyFiltersProvider);
    final filtersNotifier = ref.read(historyFiltersProvider.notifier);
    final listAsync = ref.watch(historyListProvider);
    final plans = ref.watch(plansProvider).value ?? const <WorkoutPlan>[];
    final inPounds =
        ref.watch(userProfileProvider).value?.weightUnit == WeightUnit.lb;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Historique'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Liste'),
              Tab(text: 'Calendrier'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                // ... tout le contenu existant du Column (puces de période,
                // puces de programme, barre de chargement, liste) ...
              ],
            ),
            const CalendarView(),
          ],
        ),
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.state});

  final HistoryListState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Text(
              Failure.from(state.loadMoreError!).message,
              style: AppTextStyles.caption,
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: ref.read(historyListProvider.notifier).loadMore,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (state.hasMore) {
      return Center(
        child: TextButton(
          onPressed: ref.read(historyListProvider.notifier).loadMore,
          child: const Text('Charger plus'),
        ),
      );
    }
    return const SizedBox(height: AppSpacing.lg);
  }
}
