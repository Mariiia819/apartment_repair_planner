/// Налаштування проєкту Supabase (Project Settings → API Keys).
/// Publishable key можна зберігати в клієнтському коді: доступ до файлів
/// обмежують політики bucket'а (Storage Policies), а не секретність ключа.
class SupabaseConfig {
  static const url = 'https://ysbtnygxzibapngiymkv.supabase.co';
  static const publishableKey = 'sb_publishable_zPg0kWpxpcv21giOxFqyZw_OB2aSmVv';

  /// Публічний bucket для фото етапів і профілю.
  static const bucket = 'images';
}
