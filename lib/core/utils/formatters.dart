abstract final class Formatters {
  static const _months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];
  static const _kgToLb = 2.20462;

  static String duration(Duration d) {
    if (d.inHours == 0) return '${d.inMinutes} min';
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    return '${d.inHours} h $minutes';
  }

  /// Volume arrondi, avec séparateur de milliers : « 1 630 kg ».
  static String volume(double kg, {bool inPounds = false}) {
    final value = (inPounds ? kg * _kgToLb : kg).round();
    final grouped = value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ' ',
    );
    return '$grouped ${inPounds ? 'lb' : 'kg'}';
  }

  /// Poids corporel avec une décimale si nécessaire : « 75 kg », « 75,5 kg ».
  static String weight(double kg, {bool inPounds = false}) {
    final value = inPounds ? kg * _kgToLb : kg;
    var text = value.toStringAsFixed(1).replaceAll('.', ',');
    if (text.endsWith(',0')) text = text.substring(0, text.length - 2);
    return '$text ${inPounds ? 'lb' : 'kg'}';
  }

  static String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

  static String date(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  /// Temps de repos : « 45 s », « 1 min », « 1 min 30 ».
  static String restTime(int seconds) {
    if (seconds < 60) return '$seconds s';
    final minutes = seconds ~/ 60;
    final rest = seconds % 60;
    return rest == 0 ? '$minutes min' : '$minutes min $rest';
  }

  /// Durée au format chronomètre : « 00:42:10 ».
  static String clock(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:'
        '${two(d.inSeconds.remainder(60))}';
  }

  /// Minuteur de repos : « 01:24 ».
  static String minutesSeconds(int totalSeconds) {
    String two(int n) => n.toString().padLeft(2, '0');
    final s = totalSeconds < 0 ? 0 : totalSeconds;
    return '${two(s ~/ 60)}:${two(s % 60)}';
  }

  static const _weekdays = [
    'lun.',
    'mar.',
    'mer.',
    'jeu.',
    'ven.',
    'sam.',
    'dim.',
  ];
  static const _monthNames = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];

  /// « lun. 23 nov. »
  static String dateWithWeekday(DateTime d) =>
      '${_weekdays[d.weekday - 1]} ${shortDate(d)}';

  /// « Novembre 2026 »
  static String monthYear(DateTime d) {
    final name = _monthNames[d.month - 1];
    return '${name[0].toUpperCase()}${name.substring(1)} ${d.year}';
  }

  /// Nombre avec décimales utiles seulement : « 75 », « 75,5 ».
  static String decimal(double value, {int digits = 1}) {
    var text = value.toStringAsFixed(digits).replaceAll('.', ',');
    if (digits > 0 && text.contains(',')) {
      text = text.replaceFirst(RegExp(r',?0+$'), '');
    }
    return text;
  }

  /// Variation avec signe : « +1,2 », « −0,8 », « 0 ».
  static String signed(double value, {int digits = 1}) {
    final rounded = double.parse(value.toStringAsFixed(digits));
    if (rounded == 0) return '0';
    final sign = rounded > 0 ? '+' : '−';
    return '$sign${decimal(rounded.abs(), digits: digits)}';
  }

  /// « lun. », « mar. »… (1 = lundi).
  static String weekdayShort(int weekday) => _weekdays[weekday - 1];

  /// Minutes depuis minuit → « 18:30 ».
  static String minutesToClock(int minutes) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(minutes ~/ 60)}:${two(minutes % 60)}';
  }

  /// Heure d'une date → « 18:30 ».
  static String time(DateTime d) => minutesToClock(d.hour * 60 + d.minute);
}
