import '../entities/user_profile.dart';

abstract interface class ProfileRepository {
  /// Émet null tant que le document n'existe pas.
  Stream<UserProfile?> watchProfile(String uid);

  Future<void> createProfileIfMissing({
    required String uid,
    required String displayName,
    String? email,
  });

  Future<void> saveProfile(UserProfile profile);
}
