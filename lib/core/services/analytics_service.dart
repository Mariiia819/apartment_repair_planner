import 'package:firebase_analytics/firebase_analytics.dart';

/// Обгортка над FirebaseAnalytics, щоб не розкидати виклики по екранах.
class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  /// Перехід на екран.
  Future<void> logScreenView(String screenName) =>
      _analytics.logScreenView(screenName: screenName, screenClass: screenName);

  Future<void> logLogin() => _analytics.logLogin(loginMethod: 'email');

  Future<void> logSignUp() => _analytics.logSignUp(signUpMethod: 'email');

  /// Кастомна подія: натискання на картку швидкого переходу.
  Future<void> logQuickLinkOpened(String section) => _analytics.logEvent(
    name: 'quick_link_opened',
    parameters: {'section': section},
  );
}
