import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/auth/domain/entities/app_user.dart';
import 'package:gymtrack/features/auth/presentation/providers/auth_providers.dart';
import 'package:gymtrack/features/history/presentation/providers/history_providers.dart';

import '../helpers/history_fakes.dart';

ProviderContainer makeContainer(FakeSessionHistoryRepository repo) {
  final container = ProviderContainer(
    overrides: [
      authStateProvider.overrideWith(
        (ref) => Stream.value(const AppUser(uid: 'u1')),
      ),
      sessionHistoryRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<HistoryListState> firstPage(ProviderContainer container) async {
  await container.read(authStateProvider.future);
  return container.read(historyListProvider.future);
}

HistoryListState? current(ProviderContainer c) =>
    c.read(historyListProvider).value;

void main() {
  test('la première page contient historyPageSize séances', () async {
    final repo = FakeSessionHistoryRepository(makeSessions(45));
    final container = makeContainer(repo);

    final state = await firstPage(container);

    expect(state.items, hasLength(historyPageSize));
    expect(state.hasMore, isTrue);
  });

  test('loadMore ajoute les pages suivantes jusqu\'à la fin', () async {
    final repo = FakeSessionHistoryRepository(makeSessions(45));
    final container = makeContainer(repo);
    await firstPage(container);
    final notifier = container.read(historyListProvider.notifier);

    await notifier.loadMore();
    expect(current(container)!.items, hasLength(40));
    expect(current(container)!.hasMore, isTrue);

    await notifier.loadMore();
    expect(current(container)!.items, hasLength(45));
    expect(current(container)!.hasMore, isFalse);

    // Plus rien à charger : aucune requête supplémentaire.
    final fetches = repo.fetchCount;
    await notifier.loadMore();
    expect(repo.fetchCount, fetches);
  });

  test('pas de doublon entre les pages', () async {
    final repo = FakeSessionHistoryRepository(makeSessions(45));
    final container = makeContainer(repo);
    await firstPage(container);
    final notifier = container.read(historyListProvider.notifier);
    await notifier.loadMore();
    await notifier.loadMore();

    final ids = current(container)!.items.map((s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test(
    'échec du chargement suivant : la liste est conservée, puis réessai',
    () async {
      final repo = FakeSessionHistoryRepository(makeSessions(45));
      final container = makeContainer(repo);
      await firstPage(container);
      final notifier = container.read(historyListProvider.notifier);

      repo.failNext = true;
      await notifier.loadMore();
      expect(current(container)!.items, hasLength(20));
      expect(current(container)!.loadMoreError, isNotNull);
      expect(current(container)!.isLoadingMore, isFalse);

      await notifier.loadMore();
      expect(current(container)!.items, hasLength(40));
      expect(current(container)!.loadMoreError, isNull);
    },
  );

  test('changer de filtre repart de la première page', () async {
    final repo = FakeSessionHistoryRepository(makeSessions(45, planId: 'p1'));
    final container = makeContainer(repo);
    await firstPage(container);
    await container.read(historyListProvider.notifier).loadMore();

    container.read(historyFiltersProvider.notifier).setPlan('p1');
    final state = await container.read(historyListProvider.future);

    // 45 séances, une sur deux appartient à « p1 » : 23 séances.
    expect(state.items.every((s) => s.planId == 'p1'), isTrue);
    expect(state.items, hasLength(historyPageSize));
    expect(state.hasMore, isTrue);
  });

  test('removeLocally retire une séance de la liste', () async {
    final repo = FakeSessionHistoryRepository(makeSessions(5));
    final container = makeContainer(repo);
    await firstPage(container);

    container.read(historyListProvider.notifier).removeLocally('s2');

    expect(current(container)!.items.map((s) => s.id), isNot(contains('s2')));
    expect(current(container)!.items, hasLength(4));
  });

  test(
    'supprimer une séance appelle le dépôt et met la liste à jour',
    () async {
      final repo = FakeSessionHistoryRepository(makeSessions(5));
      final container = makeContainer(repo);
      await firstPage(container);

      final ok = await container
          .read(historyControllerProvider.notifier)
          .delete('s1');

      expect(ok, isTrue);
      expect(repo.deleted, ['s1']);
      expect(current(container)!.items.map((s) => s.id), isNot(contains('s1')));
    },
  );
}
