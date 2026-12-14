import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'firestore_paths.dart';

/// Помилка з зрозумілим для користувача текстом.
class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

/// Вся робота з Firebase Auth винесена сюди, щоб екрани не залежали
/// від Firebase напряму.
/// У ЛР5 репозиторій створюється один раз у main.dart і передається
/// в провайдери через конструктор (Dependency Injection).
/// У ЛР6 профіль додатково дублюється в Firestore (users/{uid}),
/// щоб дані користувача були в базі разом з його етапами, кошторисом і матеріалами.
class AuthRepository {
  AuthRepository({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  User? get currentUser => _auth.currentUser;

  /// Записує профіль у документ users/{uid} (merge — не стирає інші поля).
  /// Помилка Firestore не повинна ламати вхід чи зміну імені,
  /// бо головне джерело профілю — Firebase Auth.
  Future<void> _syncProfileDoc(Map<String, dynamic> data) async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await _db.collection(FirestorePaths.users).doc(user.uid).set({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      debugPrint('Не вдалося оновити профіль у Firestore: ${e.code}');
    }
  }

  /// Стрім змін користувача (вхід, вихід, зміна імені/фото).
  Stream<User?> userChanges() => _auth.userChanges();

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.updateDisplayName(name);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFromCode(e.code));
    }
    await _syncProfileDoc({
      'name': name,
      // Саме email з акаунта: Firebase приводить його до нижнього регістру,
      // і правило Firestore порівнює його з request.auth.token.email.
      'email': _auth.currentUser?.email,
      'photoUrl': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFromCode(e.code));
    }
    // Для акаунтів, створених до ЛР6, документа users/{uid} ще немає.
    final user = _auth.currentUser;
    await _syncProfileDoc({
      'name': user?.displayName ?? '',
      'email': user?.email,
      'photoUrl': user?.photoURL,
    });
  }

  Future<void> sendPasswordReset({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFromCode(e.code));
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> updateName(String name) async {
    try {
      await _auth.currentUser?.updateDisplayName(name);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFromCode(e.code));
    }
    await _syncProfileDoc({'name': name, 'email': _auth.currentUser?.email});
  }

  Future<void> updatePhoto(String photoUrl) async {
    try {
      await _auth.currentUser?.updatePhotoURL(photoUrl);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFromCode(e.code));
    }
    await _syncProfileDoc({'photoUrl': photoUrl});
  }

  /// Зміна пароля. Спочатку підтверджуємо особу поточним паролем
  /// (reauthenticateWithCredential), щоб не отримати requires-recent-login,
  /// а потім встановлюємо новий пароль.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw AuthException('Користувач не авторизований');
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw AuthException('Поточний пароль введено невірно');
      }
      throw AuthException(_messageFromCode(e.code));
    }
    try {
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFromCode(e.code));
    }
  }

  String _messageFromCode(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Невірний формат email';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Не вдалося увійти. Перевірте email і пароль';
      case 'email-already-in-use':
        return 'Акаунт з таким email вже існує';
      case 'weak-password':
        return 'Пароль занадто простий (мінімум 6 символів)';
      case 'user-disabled':
        return 'Цей акаунт заблоковано';
      case 'too-many-requests':
        return 'Забагато спроб. Спробуйте пізніше';
      case 'network-request-failed':
        return 'Немає з\'єднання з інтернетом';
      case 'requires-recent-login':
        return 'Потрібно увійти повторно';
      default:
        return 'Сталася помилка. Спробуйте ще раз';
    }
  }
}
