import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/core/utils/formatters.dart';

void main() {
  test('duration', () {
    expect(Formatters.duration(const Duration(minutes: 42)), '42 min');
    expect(Formatters.duration(const Duration(hours: 1, minutes: 5)), '1 h 05');
    expect(Formatters.duration(Duration.zero), '0 min');
  });

  test('volume kg et lb', () {
    expect(Formatters.volume(0), '0 kg');
    expect(Formatters.volume(1630), '1 630 kg');
    expect(Formatters.volume(1000, inPounds: true), '2 205 lb');
  });

  test('weight', () {
    expect(Formatters.weight(75), '75 kg');
    expect(Formatters.weight(75.5), '75,5 kg');
  });

  test('dates', () {
    expect(Formatters.shortDate(DateTime(2026, 11, 16)), '16 nov.');
    expect(Formatters.date(DateTime(2026, 3, 5)), '05/03/2026');
  });
}
