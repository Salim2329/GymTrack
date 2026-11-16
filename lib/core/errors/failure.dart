import 'app_exception.dart';

/// Erreur exposée à l'interface, avec un message compréhensible.
class Failure {
  const Failure(this.message);

  factory Failure.from(Object error) {
    if (error is AppException) return Failure(error.message);
    return const Failure('Une erreur inattendue est survenue. Réessaie.');
  }

  final String message;
}
