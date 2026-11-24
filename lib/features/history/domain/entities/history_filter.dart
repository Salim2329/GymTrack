const _unset = Object();

enum HistoryPeriod {
  all('Tout'),
  last7Days('7 jours'),
  last30Days('30 jours'),
  last3Months('3 mois'),
  thisYear('Cette année');

  const HistoryPeriod(this.label);
  final String label;

  /// Début de la période (minuit, heure locale) ; null : sans limite.
  DateTime? startDate(DateTime now) {
    switch (this) {
      case HistoryPeriod.all:
        return null;
      case HistoryPeriod.last7Days:
        return DateTime(now.year, now.month, now.day - 6);
      case HistoryPeriod.last30Days:
        return DateTime(now.year, now.month, now.day - 29);
      case HistoryPeriod.last3Months:
        return DateTime(now.year, now.month - 3, now.day);
      case HistoryPeriod.thisYear:
        return DateTime(now.year);
    }
  }
}

class HistoryFilter {
  const HistoryFilter({this.period = HistoryPeriod.all, this.planId});

  final HistoryPeriod period;
  final String? planId;

  bool get isActive => period != HistoryPeriod.all || planId != null;

  HistoryFilter copyWith({HistoryPeriod? period, Object? planId = _unset}) {
    return HistoryFilter(
      period: period ?? this.period,
      planId: identical(planId, _unset) ? this.planId : planId as String?,
    );
  }
}
