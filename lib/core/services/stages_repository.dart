import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/stage.dart';
import 'firestore_paths.dart';

/// Контракт доступу до етапів ремонту. Провайдер працює з інтерфейсом,
/// тому в тестах замість Firestore підставляється MockStagesRepository.
abstract interface class StagesRepository {
  Future<List<Stage>> getStages();
  Future<Stage> addStage(Stage stage);
  Future<void> updateStage(Stage stage);
  Future<void> deleteStage(String id);
}

/// Реалізація на Cloud Firestore: колекція users/{uid}/stages.
class FirestoreStagesRepository implements StagesRepository {
  FirestoreStagesRepository(this._paths);

  final FirestorePaths _paths;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _paths.userCollection(FirestorePaths.stages);

  @override
  Future<List<Stage>> getStages() async {
    // Сортуємо за датою створення, щоб порядок не "стрибав".
    final snapshot = await _collection.orderBy('createdAt').get();
    return snapshot.docs
        .map((doc) => Stage.fromMap(doc.id, doc.data()))
        .toList();
  }

  @override
  Future<Stage> addStage(Stage stage) async {
    // doc() без аргументу генерує унікальний id ще до запису.
    final ref = _collection.doc();
    await ref.set({
      ...stage.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return stage.copyWith(id: ref.id);
  }

  @override
  Future<void> updateStage(Stage stage) => _collection.doc(stage.id).update({
    ...stage.toMap(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> deleteStage(String id) => _collection.doc(id).delete();
}
