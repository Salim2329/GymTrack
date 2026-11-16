import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._dataSource);

  final ProfileRemoteDataSource _dataSource;

  @override
  Stream<UserProfile?> watchProfile(String uid) =>
      _dataSource.watchProfile(uid);

  @override
  Future<void> createProfileIfMissing({
    required String uid,
    required String displayName,
    String? email,
  }) => _dataSource.createProfileIfMissing(
    uid: uid,
    displayName: displayName,
    email: email,
  );

  @override
  Future<void> saveProfile(UserProfile profile) =>
      _dataSource.saveProfile(profile);
}
