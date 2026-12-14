import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/services/analytics_service.dart';
import '../core/services/auth_repository.dart';

/// Стан автентифікації: ще перевіряємо / увійшов / не увійшов.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Керування станом реєстрації та входу (ЛР5, завдання 3.1).
/// Екран входу більше не тримає _isLoading у собі — він бере все звідси.
class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  StreamSubscription<User?>? _subscription;

  AuthProvider(this._authRepository) {
    // Слухаємо Firebase: вхід, вихід, відновлення сеансу після перезапуску.
    _subscription = _authRepository.userChanges().listen((user) {
      _status = user != null
          ? AuthStatus.authenticated
          : AuthStatus.unauthenticated;
      notifyListeners();
    });
  }

  AuthStatus _status = AuthStatus.unknown;
  bool _isLoading = false;
  bool _isSendingReset = false;
  String? _errorMessage;

  AuthStatus get status => _status;

  /// Йде вхід або реєстрація — кнопка має бути заблокована.
  bool get isLoading => _isLoading;

  /// Йде надсилання листа для відновлення пароля.
  bool get isSendingReset => _isSendingReset;

  /// Текст останньої помилки, зрозумілий користувачу.
  String? get errorMessage => _errorMessage;

  /// Повертає true, якщо вхід успішний.
  Future<bool> signIn({required String email, required String password}) async {
    _startLoading();
    try {
      await _authRepository.signIn(email: email, password: password);
      await AnalyticsService.instance.logLogin();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _stopLoading();
    }
  }

  /// Повертає true, якщо реєстрація успішна.
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _startLoading();
    try {
      await _authRepository.signUp(
        name: name,
        email: email,
        password: password,
      );
      await AnalyticsService.instance.logSignUp();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _stopLoading();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _isSendingReset = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authRepository.sendPasswordReset(email: email);
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _isSendingReset = false;
      notifyListeners();
    }
  }

  Future<void> signOut() => _authRepository.signOut();

  void _startLoading() {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
  }

  void _stopLoading() {
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
