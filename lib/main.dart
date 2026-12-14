import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:provider/provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'package:firebase_analytics/firebase_analytics.dart';

import 'firebase_options.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_colors.dart';
import 'core/services/auth_repository.dart';
import 'core/services/estimate_repository.dart';
import 'core/services/firestore_paths.dart';
import 'core/services/materials_repository.dart';
import 'core/services/settings_storage.dart';
import 'core/services/stages_repository.dart';
import 'core/services/storage_repository.dart';
import 'core/services/supabase_config.dart';
import 'providers/auth_provider.dart';
import 'providers/estimate_provider.dart';
import 'providers/materials_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/stages_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';

// DSN з налаштувань проєкту на sentry.io (Settings → Client Keys (DSN))
const String sentryDsn =
    'https://85deefc2c591a72f8ef4943ace046ff9@o4512447578177536.ingest.de.sentry.io/4512447591743568';

void main() async {
  // Обов'язково для ініціалізації асинхронних служб до запуску додатку
  WidgetsFlutterBinding.ensureInitialized();

  // Ініціалізуємо Firebase під поточну платформу
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Хмарне сховище файлів — Supabase Storage (ЛР6, завдання 8b)
  await sb.Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  // ЛР7: налаштування середовища (dev / prod) з .env-файлу.
  // У prod налагоджувальні повідомлення вимикаємо повністю.
  if (!AppConfig.enableLogging) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  debugPrint('AppConfig: ${AppConfig.describe()}');
  await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(
    AppConfig.analyticsEnabled,
  );

  if (kIsWeb) {
    if (!AppConfig.sentryEnabled) {
      // dev: помилки лише в консолі браузера, у Sentry не надсилаються.
      runApp(const AppProviders());
      return;
    }
    // Crashlytics не підтримується у Web, тому тут використовуємо Sentry.
    // Sentry сам перехоплює необроблені помилки Flutter і Dart.
    await SentryFlutter.init((options) {
      options.dsn = sentryDsn;
      options.environment = AppConfig.environment.name;
    }, appRunner: () => runApp(const AppProviders()));
  } else {
    // Помилки, які перехопив Flutter-фреймворк
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    // Інші необроблені помилки
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    runApp(const AppProviders());
  }
}

/// Тут створюються репозиторії та менеджери стану (Provider) для всього
/// застосунку. Вони розміщені НАД MaterialApp ("Lifting State Up"),
/// тому доступні на будь-якому екрані, у діалогах і після Navigator.push.
class AppProviders extends StatelessWidget {
  const AppProviders({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // --- Репозиторії та сховище (звичайний Provider, бо вони не змінюються) ---
        // ЛР6: Mock-дані замінено на Cloud Firestore, файли — у Supabase Storage.
        Provider<AuthRepository>(create: (_) => AuthRepository()),
        Provider<FirestorePaths>(create: (_) => FirestorePaths()),
        Provider<StagesRepository>(
          create: (context) =>
              FirestoreStagesRepository(context.read<FirestorePaths>()),
        ),
        Provider<EstimateRepository>(
          create: (context) =>
              FirestoreEstimateRepository(context.read<FirestorePaths>()),
        ),
        Provider<MaterialsRepository>(
          create: (context) =>
              FirestoreMaterialsRepository(context.read<FirestorePaths>()),
        ),
        Provider<FileStorageRepository>(
          create: (_) => SupabaseFileStorageRepository(),
        ),
        Provider<SettingsStorage>(create: (_) => SettingsStorage()),

        // --- Менеджери стану (ChangeNotifierProvider) ---
        // Залежності передаються через конструктор (Dependency Injection).
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(context.read<AuthRepository>()),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (context) => ProfileProvider(
            context.read<AuthRepository>(),
            context.read<FileStorageRepository>(),
          ),
        ),
        ChangeNotifierProvider<StagesProvider>(
          create: (context) => StagesProvider(
            context.read<StagesRepository>(),
            context.read<FileStorageRepository>(),
            context.read<SettingsStorage>(),
          ),
        ),
        ChangeNotifierProvider<EstimateProvider>(
          create: (context) =>
              EstimateProvider(context.read<EstimateRepository>()),
        ),
        ChangeNotifierProvider<MaterialsProvider>(
          create: (context) => MaterialsProvider(
            context.read<MaterialsRepository>(),
            context.read<SettingsStorage>(),
          ),
        ),
      ],
      child: const ApartmentRepairPlannerApp(),
    );
  }
}

class ApartmentRepairPlannerApp extends StatelessWidget {
  const ApartmentRepairPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Назва з конфігурації середовища — у браузері це заголовок вкладки.
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      // У dev поверх усіх екранів показуємо стрічку "DEV",
      // щоб тестову версію не сплутати з робочою.
      builder: (context, child) => AppConfig.isDev
          ? Banner(
              message: 'DEV',
              location: BannerLocation.topEnd,
              color: AppColors.accent,
              child: child!,
            )
          : child!,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.ink,
          primary: AppColors.ink,
          secondary: AppColors.accent,
        ),
        fontFamily: 'Roboto',
      ),
      // Consumer слухає AuthProvider: після входу показує головний екран,
      // після виходу — екран входу. Якщо користувач уже входив раніше,
      // сеанс відновлюється і одразу відкривається головний екран.
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          switch (auth.status) {
            case AuthStatus.unknown:
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            case AuthStatus.authenticated:
              return const HomeShell();
            case AuthStatus.unauthenticated:
              return const AuthScreen();
          }
        },
      ),
    );
  }
}
