import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/core/utils/formatters.dart';
import 'package:gymtrack/features/history/domain/entities/history_filter.dart';

void main() {
  // Mercredi 18 novembre 2026.
  final now = DateTime(2026, 11, 18, 15, 30);

  group('HistoryPeriod.startDate', () {
    test('tout : pas de limite', () {
      expect(HistoryPeriod.all.startDate(now), isNull);
    });

    test('7 jours : aujourd\'hui compris, à minuit', () {
      expect(HistoryPeriod.last7Days.startDate(now), DateTime(2026, 11, 12));
    });

    test('30 jours : franchit le changement de mois', () {
      expect(HistoryPeriod.last30Days.startDate(now), DateTime(2026, 10, 20));
    });

    test('3 mois : franchit le changement d\'année', () {
      expect(
        HistoryPeriod.last3Months.startDate(DateTime(2026, 1, 15)),
        DateTime(2025, 10, 15),
      );
    });

    test('cette année : 1er janvier', () {
      expect(HistoryPeriod.thisYear.startDate(now), DateTime(2026));
    });
  });

  group('HistoryFilter', () {
    test('par défaut : inactif', () {
      expect(const HistoryFilter().isActive, isFalse);
    });

    test('actif dès qu\'une période ou un programme est choisi', () {
      expect(
        const HistoryFilter(period: HistoryPeriod.last7Days).isActive,
        isTrue,
      );
      expect(const HistoryFilter(planId: 'p1').isActive, isTrue);
    });

    test('copyWith peut retirer le programme', () {
      final filter = const HistoryFilter(planId: 'p1').copyWith(planId: null);
      expect(filter.planId, isNull);
    });

    test('copyWith garde le programme si on ne le précise pas', () {
      final filter = const HistoryFilter(planId: 'p1')
          .copyWith(period: HistoryPeriod.thisYear);
      expect(filter.planId, 'p1');
    });
  });

  test('formats de date de l\'historique', () {
    expect(Formatters.dateWithWeekday(DateTime(2026, 11, 23)), 'lun. 23 nov.');
    expect(Formatters.monthYear(DateTime(2026, 11, 5)), 'Novembre 2026');
    expect(Formatters.monthYear(DateTime(2026, 8, 1)), 'Août 2026');
  });
}
