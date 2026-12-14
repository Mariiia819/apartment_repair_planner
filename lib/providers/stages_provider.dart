import 'package:flutter/foundation.dart';

import '../core/services/settings_storage.dart';
import '../core/services/stages_repository.dart';
import '../core/services/storage_repository.dart';
import '../models/stage.dart';
import 'load_status.dart';

/// Стан списку етапів ремонту: завантаження з Firestore, фільтр,
/// CRUD-операції та фото етапів у Supabase Storage (ЛР6).
class StagesProvider extends ChangeNotifier {
  final StagesRepository _repository;
  final FileStorageRepository _storage;
  final SettingsStorage _settings;

  StagesProvider(this._repository, this._storage, this._settings);

  List<Stage> _all = [];
  LoadStatus _status = LoadStatus.initial;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  String? _errorMessage;

  /// 'all' або назва статусу (StageStatus.name). Зберігається в SharedPreferences.
  String _filter = 'all';

  LoadStatus get status => _status;
  bool get isSaving => _isSaving;

  /// Йде завантаження фото у хмарне сховище.
  bool get isUploadingPhoto => _isUploadingPhoto;
  String? get errorMessage => _errorMessage;
  String get filter => _filter;

  /// Усі етапи (для статистики на головній).
  List<Stage> get allStages => List.unmodifiable(_all);

  /// Етапи з урахуванням вибраного фільтра (для списку на екрані).
  List<Stage> get stages {
    if (_filter == 'all') return List.unmodifiable(_all);
    return _all.where((s) => s.status.name == _filter).toList();
  }

  Stage? byId(String id) {
    for (final s in _all) {
      if (s.id == id) return s;
    }
    return null;
  }

  // --- Статистика для головного екрана ---
  int get doneCount => _all.where((s) => s.status == StageStatus.done).length;

  /// Середній прогрес усіх етапів від 0.0 до 1.0.
  double get averageProgress {
    if (_all.isEmpty) return 0;
    final sum = _all.fold<int>(0, (acc, s) => acc + s.progress);
    return sum / _all.length / 100;
  }

  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    _all = [];
    notifyListeners();
    try {
      _filter = await _settings.getStagesFilter();
      // Дані з Firestore: users/{uid}/stages
      _all = await _repository.getStages();
      _status = LoadStatus.loaded;
    } catch (_) {
      _status = LoadStatus.error;
      _errorMessage = 'Не вдалося завантажити етапи';
    }
    notifyListeners();
  }

  Future<void> setFilter(String value) async {
    _filter = value;
    notifyListeners();
    await _settings.setStagesFilter(value);
  }

  Future<bool> add(Stage stage) => _save(() async {
    final created = await _repository.addStage(stage);
    _all = [..._all, created];
  });

  Future<bool> update(Stage stage) => _save(() async {
    await _repository.updateStage(stage);
    _replace(stage);
  });

  /// Видаляє етап з Firestore, а потім його фото зі Storage.
  Future<bool> delete(String id) => _save(() async {
    final photos = byId(id)?.photoUrls ?? const <String>[];
    await _repository.deleteStage(id);
    _all = _all.where((s) => s.id != id).toList();
    await _deleteFilesQuietly(photos);
  });

  /// Завантажує фото у Storage і додає його URL до документа етапу.
  Future<bool> addPhoto({
    required String stageId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (byId(stageId) == null) return false;
    _isUploadingPhoto = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final url = await _storage.uploadStagePhoto(
        stageId: stageId,
        bytes: bytes,
        fileName: fileName,
      );
      // Беремо актуальну версію етапу — його могли змінити під час завантаження.
      final stage = byId(stageId)!;
      final updated = stage.copyWith(photoUrls: [...stage.photoUrls, url]);
      await _repository.updateStage(updated);
      _replace(updated);
      return true;
    } on StorageException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Не вдалося додати фото. Спробуйте ще раз';
      return false;
    } finally {
      _isUploadingPhoto = false;
      notifyListeners();
    }
  }

  /// Прибирає URL з етапу і видаляє сам файл зі Storage.
  Future<bool> removePhoto({required String stageId, required String url}) {
    return _save(() async {
      final stage = byId(stageId);
      if (stage == null) return;
      final updated = stage.copyWith(
        photoUrls: stage.photoUrls.where((u) => u != url).toList(),
      );
      await _repository.updateStage(updated);
      _replace(updated);
      await _deleteFilesQuietly([url]);
    });
  }

  void _replace(Stage stage) {
    _all = [for (final s in _all) s.id == stage.id ? stage : s];
  }

  /// Файл, що не видалився, не повинен ламати операцію для користувача:
  /// запис у базі вже змінено, а "сирота" у Storage нічого не показує.
  Future<void> _deleteFilesQuietly(List<String> urls) async {
    for (final url in urls) {
      try {
        await _storage.deleteByUrl(url);
      } catch (e) {
        debugPrint('Не вдалося видалити файл $url: $e');
      }
    }
  }

  /// Спільна обгортка для створення / редагування / видалення:
  /// вмикає isSaving, ловить помилку і сповіщає віджети.
  Future<bool> _save(Future<void> Function() action) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (_) {
      _errorMessage = 'Не вдалося зберегти зміни. Спробуйте ще раз';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
