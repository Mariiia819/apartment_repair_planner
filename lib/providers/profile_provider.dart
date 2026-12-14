import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/services/auth_repository.dart';
import '../core/services/storage_repository.dart';

/// Керування станом профілю: завантаження та редагування даних
/// користувача (ЛР5, завдання 3.2).
class ProfileProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  final FileStorageRepository _storage;
  StreamSubscription<User?>? _subscription;

  ProfileProvider(this._authRepository, this._storage) {
    _loadFrom(_authRepository.currentUser);
    // userChanges спрацьовує і після зміни імені чи фото,
    // тому дані профілю на всіх екранах оновлюються автоматично.
    _subscription = _authRepository.userChanges().listen((user) {
      _loadFrom(user);
      notifyListeners();
    });
  }

  String _name = '';
  String _email = '';
  String? _photoUrl;

  bool _isSavingName = false;
  bool _isChangingPassword = false;
  bool _isUpdatingPhoto = false;
  String? _errorMessage;

  String get name => _name;
  String get email => _email;
  String? get photoUrl => _photoUrl;

  bool get isSavingName => _isSavingName;
  bool get isChangingPassword => _isChangingPassword;
  bool get isUpdatingPhoto => _isUpdatingPhoto;
  String? get errorMessage => _errorMessage;

  /// Ініціали для аватарки, якщо фото немає ("Марія Мищатин" → "ММ").
  String get initials {
    final parts = _name.trim().split(' ').where((p) => p.isNotEmpty);
    final result = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return result.isEmpty ? '?' : result;
  }

  void _loadFrom(User? user) {
    _name = user?.displayName ?? '';
    _email = user?.email ?? '';
    _photoUrl = user?.photoURL;
  }

  Future<bool> updateName(String newName) async {
    _isSavingName = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authRepository.updateName(newName);
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isSavingName = false;
      notifyListeners();
    }
  }

  Future<bool> updatePhoto(String url) async {
    _isUpdatingPhoto = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authRepository.updatePhoto(url);
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isUpdatingPhoto = false;
      notifyListeners();
    }
  }

  /// Завантажує власне фото у Supabase Storage і ставить його як фото профілю.
  /// Старе фото з нашого сховища після цього видаляється.
  Future<bool> uploadPhoto({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final oldUrl = _photoUrl;
    _isUpdatingPhoto = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final url = await _storage.uploadAvatar(bytes: bytes, fileName: fileName);
      await _authRepository.updatePhoto(url);
      if (oldUrl != null && oldUrl != url) {
        try {
          await _storage.deleteByUrl(oldUrl);
        } catch (e) {
          debugPrint('Старе фото не видалено: $e');
        }
      }
      return true;
    } on StorageException catch (e) {
      _errorMessage = e.message;
      return false;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isUpdatingPhoto = false;
      notifyListeners();
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isChangingPassword = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authRepository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isChangingPassword = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
