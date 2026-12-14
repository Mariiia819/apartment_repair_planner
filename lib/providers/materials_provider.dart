import 'package:flutter/foundation.dart';

import '../core/services/materials_repository.dart';
import '../core/services/settings_storage.dart';
import '../models/material_item.dart';
import 'load_status.dart';

/// Стан списку матеріалів: завантаження, фільтр, сортування та CRUD.
class MaterialsProvider extends ChangeNotifier {
  final MaterialsRepository _repository;
  final SettingsStorage _settings;

  MaterialsProvider(this._repository, this._settings);

  List<MaterialItem> _all = [];
  LoadStatus _status = LoadStatus.initial;
  bool _isSaving = false;
  String? _errorMessage;

  // Налаштування списку — зберігаються в SharedPreferences.
  bool _hideBought = false;
  String _sort = 'name'; // 'name' або 'total'

  LoadStatus get status => _status;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  bool get hideBought => _hideBought;
  String get sort => _sort;

  List<MaterialItem> get allMaterials => List.unmodifiable(_all);

  /// Список для екрана: з фільтром "сховати куплені" та сортуванням.
  List<MaterialItem> get materials {
    final list = _hideBought
        ? _all.where((m) => !m.isBought).toList()
        : [..._all];
    if (_sort == 'total') {
      list.sort((a, b) => b.total.compareTo(a.total));
    } else {
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    return list;
  }

  int get boughtCount => _all.where((m) => m.isBought).length;
  double get totalCost => _all.fold(0, (sum, m) => sum + m.total);

  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _hideBought = await _settings.getMaterialsHideBought();
      _sort = await _settings.getMaterialsSort();
      _all = await _repository.getMaterials();
      _status = LoadStatus.loaded;
    } catch (_) {
      _status = LoadStatus.error;
      _errorMessage = 'Не вдалося завантажити матеріали';
    }
    notifyListeners();
  }

  Future<void> setHideBought(bool value) async {
    _hideBought = value;
    notifyListeners();
    await _settings.setMaterialsHideBought(value);
  }

  Future<void> setSort(String value) async {
    _sort = value;
    notifyListeners();
    await _settings.setMaterialsSort(value);
  }

  Future<bool> add(MaterialItem item) => _save(() async {
    final created = await _repository.addMaterial(item);
    _all = [..._all, created];
  });

  Future<bool> update(MaterialItem item) => _save(() async {
    await _repository.updateMaterial(item);
    _all = [for (final m in _all) m.id == item.id ? item : m];
  });

  /// Швидко позначити матеріал купленим / не купленим (галочка в списку).
  Future<bool> toggleBought(MaterialItem item) =>
      update(item.copyWith(isBought: !item.isBought));

  Future<bool> delete(String id) => _save(() async {
    await _repository.deleteMaterial(id);
    _all = _all.where((m) => m.id != id).toList();
  });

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
