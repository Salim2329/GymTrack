import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'app_exception.dart';

/// Exécute une opération Firestore et convertit les erreurs techniques en
/// [AppException]. Avec [writeTimeout], une écriture non confirmée par le
/// serveur (hors ligne) est signalée au lieu d'attendre indéfiniment.
Future<T> guardFirestore<T>(
  Future<T> Function() action, {
  Duration? writeTimeout,
}) async {
  try {
    final future = action();
    return writeTimeout == null
        ? await future
        : await future.timeout(writeTimeout);
  } on TimeoutException {
    throw const AppException(
      "Pas de connexion pour l'instant. Tes modifications seront "
      'envoyées dès que le réseau reviendra.',
      code: 'timeout',
    );
  } on FirebaseException catch (e) {
    // Le message complet contient, par exemple, le lien de création d'un
    // index manquant : on le garde dans le journal de développement.
    debugPrint('Firestore ${e.code} : ${e.message}');
    throw AppException(_messageFor(e.code), code: e.code);
  }
}

String _messageFor(String code) {
  switch (code) {
    case 'permission-denied':
      return 'Accès refusé. Reconnecte-toi puis réessaie.';
    case 'unavailable':
      return 'Connexion impossible. Vérifie ta connexion internet.';
    case 'failed-precondition':
      return 'Configuration Firestore incomplète (un index est probablement '
          'manquant). Consulte le journal de l\'application.';
    default:
      return 'Une erreur est survenue. Réessaie.';
  }
}
