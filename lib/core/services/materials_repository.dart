import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/material_item.dart';
import 'firestore_paths.dart';

/// Контракт доступу до списку матеріалів.
abstract interface class MaterialsRepository {
  Future<List<MaterialItem>> getMaterials();
  Future<MaterialItem> addMaterial(MaterialItem item);
  Future<void> updateMaterial(MaterialItem item);
  Future<void> deleteMaterial(String id);
}

/// Реалізація на Cloud Firestore: колекція users/{uid}/materials.
class FirestoreMaterialsRepository implements MaterialsRepository {
  FirestoreMaterialsRepository(this._paths);

  final FirestorePaths _paths;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _paths.userCollection(FirestorePaths.materials);

  @override
  Future<List<MaterialItem>> getMaterials() async {
    final snapshot = await _collection.orderBy('createdAt').get();
    return snapshot.docs
        .map((doc) => MaterialItem.fromMap(doc.id, doc.data()))
        .toList();
  }

  @override
  Future<MaterialItem> addMaterial(MaterialItem item) async {
    final ref = _collection.doc();
    await ref.set({
      ...item.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return item.copyWith(id: ref.id);
  }

  @override
  Future<void> updateMaterial(MaterialItem item) => _collection
      .doc(item.id)
      .update({...item.toMap(), 'updatedAt': FieldValue.serverTimestamp()});

  @override
  Future<void> deleteMaterial(String id) => _collection.doc(id).delete();
}
