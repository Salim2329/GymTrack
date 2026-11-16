import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

import 'package:flutter/foundation.dart';

import '../../../profile/presentation/providers/profile_repository_provider.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) =>
      AuthRepositoryImpl(AuthRemoteDataSource(ref.watch(firebaseAuthProvider))),
);

/// Utilisateur connecté (null si déconnecté).
final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

final currentUserProvider = Provider<AppUser?>(
  (ref) => ref.watch(authStateProvider).value,
);

/// Actions d'authentification. L'état sert au chargement et aux erreurs.
class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<bool> signIn({required String email, required String password}) =>
      _run(() => _repo.signIn(email: email, password: password));

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) => _run(() async {
    await _repo.register(name: name, email: email, password: password);
    final user = _repo.currentUser;
    if (user == null) return;
    try {
      await ref
          .read(profileRepositoryProvider)
          .createProfileIfMissing(
            uid: user.uid,
            displayName: name.trim(),
            email: user.email,
          );
    } catch (e) {
      // Le compte existe : on ne fait pas échouer l'inscription.
      // Le profil pourra être complété depuis « Modifier le profil ».
      debugPrint('Création du profil impossible : $e');
    }
  });

  Future<bool> sendPasswordReset(String email) =>
      _run(() => _repo.sendPasswordReset(email));

  Future<bool> signOut() => _run(_repo.signOut);

  Future<bool> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
    return !state.hasError;
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
