import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/providers/firebase_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/session_history_remote_data_source.dart';
import '../../data/repositories/session_history_repository_impl.dart';
import '../../domain/entities/history_filter.dart';
import '../../domain/entities/session_detail.dart';
import '../../domain/entities/workout_session_summary.dart';
import '../../domain/repositories/session_history_repository.dart';

const historyPageSize = 20;

final sessionHistoryRepositoryProvider = Provider<SessionHistoryRepository>(
  (ref) => SessionHistoryRepositoryImpl(
    SessionHistoryRemoteDataSource(ref.watch(firestoreProvider)),
  ),
);

/// Toutes les séances terminées, en direct (Dashboard).
final completedSessionsProvider = StreamProvider<List<WorkoutSessionSummary>>((
  ref,
) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref
      .watch(sessionHistoryRepositoryProvider)
      .watchCompletedSessions(user.uid);
});

// --- Filtres --------------------------------------------------------------

class HistoryFiltersNotifier extends Notifier<HistoryFilter> {
  @override
  HistoryFilter build() => const HistoryFilter();

  void setPeriod(HistoryPeriod period) =>
      state = state.copyWith(period: period);

  void setPlan(String? planId) => state = state.copyWith(planId: planId);

  void reset() => state = const HistoryFilter();
}

final historyFiltersProvider =
    NotifierProvider<HistoryFiltersNotifier, HistoryFilter>(
      HistoryFiltersNotifier.new,
    );

// --- Liste paginée ----------------------------------------------------------

const _unset = Object();

class HistoryListState {
  const HistoryListState({
    required this.items,
    required this.hasMore,
    this.cursor,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<WorkoutSessionSummary> items;
  final bool hasMore;
  final Object? cursor;
  final bool isLoadingMore;
  final Object? loadMoreError;

  HistoryListState copyWith({
    List<WorkoutSessionSummary>? items,
    bool? hasMore,
    Object? cursor = _unset,
    bool? isLoadingMore,
    Object? loadMoreError = _unset,
  }) {
    return HistoryListState(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      cursor: identical(cursor, _unset) ? this.cursor : cursor,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: identical(loadMoreError, _unset)
          ? this.loadMoreError
          : loadMoreError,
    );
  }
}

class HistoryListNotifier extends AsyncNotifier<HistoryListState> {
  /// Charge la première page ; se relance quand les filtres ou
  /// l'utilisateur changent.
  @override
  Future<HistoryListState> build() async {
    final user = ref.watch(currentUserProvider);
    final filter = ref.watch(historyFiltersProvider);
    if (user == null) {
      return const HistoryListState(items: [], hasMore: false);
    }

    final page = await ref
        .read(sessionHistoryRepositoryProvider)
        .fetchPage(uid: user.uid, filter: filter, pageSize: historyPageSize);
    return HistoryListState(
      items: page.items,
      cursor: page.cursor,
      hasMore: page.hasMore,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    final user = ref.read(currentUserProvider);
    if (current == null || user == null) return;
    if (!current.hasMore || current.isLoadingMore) return;

    final loading = current.copyWith(isLoadingMore: true, loadMoreError: null);
    state = AsyncData(loading);

    try {
      final page = await ref
          .read(sessionHistoryRepositoryProvider)
          .fetchPage(
            uid: user.uid,
            filter: ref.read(historyFiltersProvider),
            pageSize: historyPageSize,
            cursor: current.cursor,
          );
      // Les filtres ont changé pendant le chargement : résultat périmé.
      if (!identical(state.value, loading)) return;
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...page.items],
          cursor: page.cursor,
          hasMore: page.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (error) {
      if (!identical(state.value, loading)) return;
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreError: error),
      );
    }
  }

  void removeLocally(String sessionId) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        items: current.items.where((s) => s.id != sessionId).toList(),
      ),
    );
  }
}

final historyListProvider =
    AsyncNotifierProvider<HistoryListNotifier, HistoryListState>(
      HistoryListNotifier.new,
    );

// --- Détail et suppression ---------------------------------------------------

final sessionDetailProvider = FutureProvider.autoDispose
    .family<SessionDetail?, String>((ref, sessionId) {
      final user = ref.watch(currentUserProvider);
      if (user == null) return Future.value(null);
      return ref
          .watch(sessionHistoryRepositoryProvider)
          .fetchDetail(uid: user.uid, sessionId: sessionId);
    });

class HistoryController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<bool> delete(String sessionId) async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      state = AsyncError(
        const AppException('Session expirée. Reconnecte-toi.'),
        StackTrace.current,
      );
      return false;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(sessionHistoryRepositoryProvider)
          .deleteSession(uid: user.uid, sessionId: sessionId),
    );
    if (state.hasError) return false;

    ref.read(historyListProvider.notifier).removeLocally(sessionId);
    return true;
  }
}

final historyControllerProvider =
    AsyncNotifierProvider<HistoryController, void>(HistoryController.new);
