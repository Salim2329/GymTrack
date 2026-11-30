import '../../../../core/utils/formatters.dart';
import '../../domain/entities/body_measurement.dart';

abstract final class MetricFormat {
  static const _kgToLb = 2.20462;

  static bool _isLb(BodyMetric metric, bool inPounds) =>
      metric == BodyMetric.weight && inPounds;

  /// Valeur à afficher (le poids est converti en lb si demandé).
  static double toDisplay(
    BodyMetric metric,
    double value, {
    required bool inPounds,
  }) => _isLb(metric, inPounds) ? value * _kgToLb : value;

  static String unit(BodyMetric metric, {required bool inPounds}) =>
      _isLb(metric, inPounds) ? 'lb' : metric.unit;

  /// « 75,5 kg », « 98 cm »
  static String value(
    BodyMetric metric,
    double value, {
    required bool inPounds,
  }) =>
      '${Formatters.decimal(toDisplay(metric, value, inPounds: inPounds))} '
      '${unit(metric, inPounds: inPounds)}';

  /// « +1,2 kg », « −0,8 cm »
  static String delta(
    BodyMetric metric,
    double delta, {
    required bool inPounds,
  }) =>
      '${Formatters.signed(toDisplay(metric, delta, inPounds: inPounds))} '
      '${unit(metric, inPounds: inPounds)}';
}
