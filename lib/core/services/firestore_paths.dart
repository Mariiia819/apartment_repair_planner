import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Структура бази Cloud Firestore:
///
///   users/{uid}                    — профіль (name, email, photoUrl, updatedAt)
///   users/{uid}/stages/{id}        — етапи ремонту
///   users/{uid}/estimate/{id}      — статті кошторису
///   users/{uid}/materials/{id}     — матеріали
///
/// Дані кожного користувача лежать у його власному документі, тому правила
/// доступу (firestore.rules) просто порівнюють {uid} з request.auth.uid.
class FirestorePaths {
  FirestorePaths({FirebaseFirestore? db, FirebaseAuth? auth})
    : db = db ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore db;
  final FirebaseAuth _auth;

  static const users = 'users';
  static const stages = 'stages';
  static const estimate = 'estimate';
  static const materials = 'materials';

  /// uid поточного користувача. Без входу працювати з даними не можна.
  String get uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Користувач не авторизований');
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> userDoc() =>
      db.collection(users).doc(uid);

  /// Підколекція поточного користувача (stages / estimate / materials).
  CollectionReference<Map<String, dynamic>> userCollection(String name) =>
      userDoc().collection(name);
}
