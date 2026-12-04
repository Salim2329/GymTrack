abstract final class Validators {
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? required(String? value, {String field = 'Ce champ'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field est obligatoire.';
    }
    return null;
  }

  static String? email(String? value) {
    final empty = required(value, field: "L'email");
    if (empty != null) return empty;
    if (!_emailRegex.hasMatch(value!.trim())) {
      return 'Entre une adresse email valide.';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Le mot de passe est obligatoire.';
    }
    if (value.length < 8) {
      return 'Le mot de passe doit contenir au moins 8 caractères.';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if (value == null || value.isEmpty) {
        return 'Confirme ton mot de passe.';
      }
      if (value != original()) return 'Les mots de passe ne correspondent pas.';
      return null;
    };
  }

  /// Accepte « 75,5 » comme « 75.5 ». Retourne null si invalide ou vide.
  static double? parseNumber(String? value) {
    final text = (value ?? '').trim().replaceAll(',', '.');
    return double.tryParse(text);
  }

  /// Champ facultatif : vide accepté, sinon un nombre dans [min, max].
  static String? Function(String?) optionalInRange({
    required String field,
    required double min,
    required double max,
    bool integer = false,
  }) {
    return (value) {
      if (value == null || value.trim().isEmpty) return null;
      final number = parseNumber(value);
      if (number == null || (integer && number != number.roundToDouble())) {
        return '$field doit être ${integer ? 'un nombre entier' : 'un nombre'}.';
      }
      if (number < min || number > max) {
        return '$field doit être comprise entre ${min.round()} et ${max.round()}.';
      }
      return null;
    };
  }

  /// Champ obligatoire : un nombre dans [min, max].
  static String? Function(String?) requiredInRange({
    required String field,
    required double min,
    required double max,
    bool integer = false,
  }) {
    final inRange = optionalInRange(
      field: field,
      min: min,
      max: max,
      integer: integer,
    );
    return (value) {
      if (value == null || value.trim().isEmpty)
        return '$field est obligatoire.';
      return inRange(value);
    };
  }
}
