import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/user_profile.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection(FirebaseConstants.users).doc(uid);

  Stream<UserProfile?> watchProfile(String uid) {
    return _doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : _fromMap(uid, data);
    });
  }

  Future<void> createProfileIfMissing({
    required String uid,
    required String displayName,
    String? email,
  }) {
    return _guard(() async {
      final doc = _doc(uid);
      final snapshot = await doc.get();
      if (snapshot.exists) return;
      await doc.set({
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'photoUrl': null,
        'birthDate': null,
        'heightCm': null,
        'currentWeightKg': null,
        'fitnessLevel': null,
        'primaryGoal': null,
        'weightUnit': WeightUnit.kg.value,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> saveProfile(UserProfile profile) {
    return _guard(() async {
      try {
        // Le Future ne se termine qu'à la confirmation du serveur : hors
        // ligne, on n'annonce donc pas un enregistrement qui n'a pas eu lieu.
        await _doc(profile.uid)
            .set(_toMap(profile), SetOptions(merge: true))
            .timeout(const Duration(seconds: 10));
      } on TimeoutException {
        throw const AppException(
          "Pas de connexion pour l'instant. Tes modifications seront "
          'envoyées dès que le réseau reviendra.',
          code: 'timeout',
        );
      }
    });
  }

  Map<String, dynamic> _toMap(UserProfile p) => {
    'uid': p.uid,
    'displayName': p.displayName,
    'email': p.email,
    'photoUrl': p.photoUrl,
    'birthDate': p.birthDate == null ? null : Timestamp.fromDate(p.birthDate!),
    'heightCm': p.heightCm,
    'currentWeightKg': p.currentWeightKg,
    'fitnessLevel': p.fitnessLevel?.value,
    'primaryGoal': p.primaryGoal?.value,
    'weightUnit': p.weightUnit.value,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  UserProfile _fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      displayName: (data['displayName'] as String?) ?? '',
      email: data['email'] as String?,
      photoUrl: data['photoUrl'] as String?,
      birthDate: (data['birthDate'] as Timestamp?)?.toDate(),
      heightCm: (data['heightCm'] as num?)?.toInt(),
      currentWeightKg: (data['currentWeightKg'] as num?)?.toDouble(),
      fitnessLevel: FitnessLevel.fromValue(data['fitnessLevel'] as String?),
      primaryGoal: PrimaryGoal.fromValue(data['primaryGoal'] as String?),
      weightUnit: WeightUnit.fromValue(data['weightUnit'] as String?),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseException catch (e) {
      throw AppException(_messageFor(e.code), code: e.code);
    }
  }

  String _messageFor(String code) {
    switch (code) {
      case 'permission-denied':
        return 'Accès refusé. Reconnecte-toi puis réessaie.';
      case 'unavailable':
        return 'Connexion impossible. Vérifie ta connexion internet.';
      default:
        return "Une erreur est survenue lors de l'accès à ton profil.";
    }
  }
}
