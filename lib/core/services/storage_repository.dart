import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'supabase_config.dart';

/// Помилка завантаження файлу з текстом для користувача.
class StorageException implements Exception {
  final String message;
  StorageException(this.message);

  @override
  String toString() => message;
}

/// Контракт хмарного файлового сховища.
/// Працюємо з байтами (Uint8List), а не з File,
/// бо dart:io File недоступний у Web, а застосунок запускається і в браузері.
abstract interface class FileStorageRepository {
  /// Завантажує фото етапу і повертає публічне посилання на нього.
  Future<String> uploadStagePhoto({
    required String stageId,
    required Uint8List bytes,
    required String fileName,
  });

  /// Завантажує фото профілю і повертає публічне посилання на нього.
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
  });

  /// Видаляє файл за його посиланням.
  Future<void> deleteByUrl(String url);
}

/// Реалізація на Supabase Storage (ЛР6, завдання 8b).
///
/// Bucket "images" публічний: файли читаються за посиланням без входу.
/// Структура файлів (у корінь bucket'а нічого не кладемо):
///   users/{uid}/avatar/{timestamp}.jpg
///   users/{uid}/stages/{stageId}/{timestamp}.jpg
/// uid береться з Firebase Auth, бо користувачі входять через Firebase.
class SupabaseFileStorageRepository implements FileStorageRepository {
  SupabaseFileStorageRepository({sb.SupabaseClient? client, FirebaseAuth? auth})
    : _client = client ?? sb.Supabase.instance.client,
      _auth = auth ?? FirebaseAuth.instance;

  final sb.SupabaseClient _client;
  final FirebaseAuth _auth;

  /// Обмеження розміру — таке саме, як file_size_limit у bucket'і.
  static const maxBytes = 5 * 1024 * 1024;

  sb.StorageFileApi get _bucket => _client.storage.from(SupabaseConfig.bucket);

  /// Частина посилання перед шляхом до файлу в публічному bucket'і.
  static const _publicPrefix =
      '${SupabaseConfig.url}/storage/v1/object/public/${SupabaseConfig.bucket}/';

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StorageException('Користувач не авторизований');
    return user.uid;
  }

  @override
  Future<String> uploadStagePhoto({
    required String stageId,
    required Uint8List bytes,
    required String fileName,
  }) => _upload(
    'users/$_uid/stages/$stageId/${_uniqueName(fileName)}',
    bytes,
    fileName,
  );

  @override
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
  }) => _upload('users/$_uid/avatar/${_uniqueName(fileName)}', bytes, fileName);

  @override
  Future<void> deleteByUrl(String url) async {
    // Сторонні посилання (готові аватарки, старі Firebase URL) — не наші файли.
    if (!isStorageUrl(url)) return;
    final path = Uri.decodeFull(url.substring(_publicPrefix.length));
    try {
      await _bucket.remove([path]);
    } on sb.StorageException catch (e) {
      throw StorageException(_messageFromError(e));
    }
  }

  /// Чи це посилання на файл у нашому bucket'і Supabase.
  static bool isStorageUrl(String url) => url.startsWith(_publicPrefix);

  Future<String> _upload(String path, Uint8List bytes, String fileName) async {
    if (bytes.lengthInBytes > maxBytes) {
      throw StorageException('Файл завеликий (максимум 5 МБ)');
    }
    try {
      // contentType потрібен, бо bucket приймає лише зображення.
      await _bucket.uploadBinary(
        path,
        bytes,
        fileOptions: sb.FileOptions(contentType: _contentType(fileName)),
      );
      return _bucket.getPublicUrl(path);
    } on sb.StorageException catch (e) {
      throw StorageException(_messageFromError(e));
    } catch (_) {
      throw StorageException('Немає з\'єднання з інтернетом');
    }
  }

  String _uniqueName(String fileName) =>
      '${DateTime.now().millisecondsSinceEpoch}.${_extension(fileName)}';

  String _extension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final ext = dot == -1 ? '' : fileName.substring(dot + 1).toLowerCase();
    return const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(ext)
        ? ext
        : 'jpg';
  }

  String _contentType(String fileName) => switch (_extension(fileName)) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    _ => 'image/jpeg',
  };

  String _messageFromError(sb.StorageException e) => switch (e.statusCode) {
    '403' || '401' => 'Немає прав на завантаження файлу',
    '413' => 'Файл завеликий (максимум 5 МБ)',
    '415' => 'Можна завантажувати лише зображення',
    '404' => 'Файл не знайдено',
    _ => 'Не вдалося завантажити файл. Спробуйте ще раз',
  };
}
