/// Середовище виконання застосунку (ЛР7).
enum AppEnvironment { dev, prod }

/// Конфігурація середовища. Значення передаються під час запуску чи збирання
/// з файлів .env.dev / .env.prod:
///
///   flutter run -d chrome --dart-define-from-file=.env.dev
///   flutter build web --release --dart-define-from-file=.env.prod
///
/// String.fromEnvironment / bool.fromEnvironment читаються на етапі компіляції,
/// тому перемикання середовища не потребує редагування коду.
/// Якщо файл не передано, застосунок запускається як dev.
///
/// Увага: усе, що тут є, потрапляє в клієнтську збірку і секретом не є.
/// Ключі з привілейованим доступом сюди класти не можна.
class AppConfig {
  AppConfig._();

  static const String _env = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  /// Назва застосунку (заголовок вкладки браузера).
  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Repair Planner DEV',
  );

  /// Чи виводити налагоджувальні повідомлення (debugPrint) у консоль.
  static const bool enableLogging = bool.fromEnvironment(
    'ENABLE_LOGGING',
    defaultValue: true,
  );

  /// Чи надсилати події у Firebase Analytics.
  /// У dev вимкнено, щоб тестові кліки не псували статистику.
  static const bool analyticsEnabled = bool.fromEnvironment(
    'ANALYTICS_ENABLED',
    defaultValue: false,
  );

  /// Чи надсилати помилки у Sentry (Web).
  static const bool sentryEnabled = bool.fromEnvironment(
    'SENTRY_ENABLED',
    defaultValue: false,
  );

  static AppEnvironment get environment =>
      _env == 'prod' ? AppEnvironment.prod : AppEnvironment.dev;

  static bool get isDev => environment == AppEnvironment.dev;

  /// Короткий опис для логів і звіту.
  static String describe() =>
      'env=${environment.name}, name="$appName", logging=$enableLogging, '
      'analytics=$analyticsEnabled, sentry=$sentryEnabled';
}
