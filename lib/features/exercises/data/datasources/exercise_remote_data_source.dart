import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/errors/firestore_guard.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/exercise_category.dart';

class ExerciseRemoteDataSource {
  ExerciseRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _writeTimeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> get _exercises =>
      _firestore.collection(FirebaseConstants.exercises);

  CollectionReference<Map<String, dynamic>> _favorites(String uid) => _firestore
      .collection(FirebaseConstants.users)
      .doc(uid)
      .collection(FirebaseConstants.favorites);

  Stream<List<ExerciseCategory>> watchCategories() {
    return _firestore
        .collection(FirebaseConstants.categories)
        .orderBy('order')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final d = doc.data();
            return ExerciseCategory(
              id: doc.id,
              name: (d['name'] as String?) ?? doc.id,
              displayName: (d['displayName'] as String?) ?? doc.id,
              icon: (d['icon'] as String?) ?? doc.id,
              order: (d['order'] as num?)?.toInt() ?? 0,
            );
          }).toList(),
        );
  }

  Stream<List<Exercise>> watchPredefinedExercises() {
    return _exercises
        .where('isCustom', isEqualTo: false)
        .snapshots()
        .map(_toExercises);
  }

  Stream<List<Exercise>> watchCustomExercises(String uid) {
    return _exercises
        .where('ownerId', isEqualTo: uid)
        .snapshots()
        .map(_toExercises);
  }

  Stream<Set<String>> watchFavoriteIds(String uid) {
    return _favorites(uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((d) => d.id).toSet());
  }

  Future<void> setFavorite({
    required String uid,
    required String exerciseId,
    required bool isFavorite,
  }) {
    final doc = _favorites(uid).doc(exerciseId);
    return guardFirestore(
      () => isFavorite
          ? doc.set({
              'exerciseId': exerciseId,
              'createdAt': FieldValue.serverTimestamp(),
            })
          : doc.delete(),
    );
  }

  Future<void> createCustomExercise({
    required String uid,
    required ExerciseDraft draft,
  }) {
    return guardFirestore(
      () => _exercises.doc().set({
        ..._draftToMap(draft),
        'imageUrl': null,
        'isCustom': true,
        'ownerId': uid,
        'createdAt': FieldValue.serverTimestamp(),
      }),
      writeTimeout: _writeTimeout,
    );
  }

  Future<void> updateCustomExercise({
    required String exerciseId,
    required ExerciseDraft draft,
  }) {
    return guardFirestore(
      () => _exercises.doc(exerciseId).update(_draftToMap(draft)),
      writeTimeout: _writeTimeout,
    );
  }

  Future<void> deleteCustomExercise({
    required String uid,
    required String exerciseId,
  }) {
    return guardFirestore(() {
      final batch = _firestore.batch();
      batch.delete(_exercises.doc(exerciseId));
      batch.delete(_favorites(uid).doc(exerciseId));
      return batch.commit();
    }, writeTimeout: _writeTimeout);
  }

  Map<String, dynamic> _draftToMap(ExerciseDraft d) => {
    'name': d.name,
    'categoryId': d.categoryId,
    'secondaryMuscles': d.secondaryMuscles,
    'equipment': d.equipment.value,
    'difficulty': d.difficulty.value,
    'description': d.description,
    'instructions': d.instructions,
  };

  List<Exercise> _toExercises(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return snapshot.docs.map(_toExercise).whereType<Exercise>().toList();
  }

  Exercise? _toExercise(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final name = d['name'] as String?;
    final categoryId = d['categoryId'] as String?;
    if (name == null || categoryId == null) return null;

    return Exercise(
      id: doc.id,
      name: name,
      categoryId: categoryId,
      equipment: Equipment.fromValue(d['equipment'] as String?),
      difficulty: Difficulty.fromValue(d['difficulty'] as String?),
      secondaryMuscles: List<String>.from(
        d['secondaryMuscles'] as List? ?? const [],
      ),
      description: d['description'] as String?,
      instructions: List<String>.from(d['instructions'] as List? ?? const []),
      imageUrl: d['imageUrl'] as String?,
      isCustom: (d['isCustom'] as bool?) ?? false,
      ownerId: d['ownerId'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
