import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/estimate_item.dart';
import 'firestore_paths.dart';

/// Контракт доступу до статей кошторису.
abstract interface class EstimateRepository {
  Future<List<EstimateItem>> getEstimate();
  Future<EstimateItem> addEstimateItem(EstimateItem item);
  Future<void> updateEstimateItem(EstimateItem item);
  Future<void> deleteEstimateItem(String id);
}

/// Реалізація на Cloud Firestore: колекція users/{uid}/estimate.
class FirestoreEstimateRepository implements EstimateRepository {
  FirestoreEstimateRepository(this._paths);

  final FirestorePaths _paths;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _paths.userCollection(FirestorePaths.estimate);

  @override
  Future<List<EstimateItem>> getEstimate() async {
    final snapshot = await _collection.orderBy('createdAt').get();
    return snapshot.docs
        .map((doc) => EstimateItem.fromMap(doc.id, doc.data()))
        .toList();
  }

  @override
  Future<EstimateItem> addEstimateItem(EstimateItem item) async {
    final ref = _collection.doc();
    await ref.set({
      ...item.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return item.copyWith(id: ref.id);
  }

  @override
  Future<void> updateEstimateItem(EstimateItem item) => _collection
      .doc(item.id)
      .update({...item.toMap(), 'updatedAt': FieldValue.serverTimestamp()});

  @override
  Future<void> deleteEstimateItem(String id) => _collection.doc(id).delete();
}
