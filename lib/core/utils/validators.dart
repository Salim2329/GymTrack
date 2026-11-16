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
}
