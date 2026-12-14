import 'package:flutter/foundation.dart';

import '../core/services/estimate_repository.dart';
import '../models/estimate_item.dart';
import 'load_status.dart';

/// Стан кошторису: завантаження, підсумки та CRUD-операції.
class EstimateProvider extends ChangeNotifier {
  final EstimateRepository _repository;

  EstimateProvider(this._repository);

  List<EstimateItem> _items = [];
  LoadStatus _status = LoadStatus.initial;
  bool _isSaving = false;
  String? _errorMessage;

  LoadStatus get status => _status;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  List<EstimateItem> get items => List.unmodifiable(_items);

  int get totalPlanned => _items.fold(0, (sum, e) => sum + e.planned);
  int get totalActual => _items.fold(0, (sum, e) => sum + e.actual);
  int get totalDifference => totalPlanned - totalActual;

  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      // Дані з Firestore: users/{uid}/estimate
      _items = await _repository.getEstimate();
      _status = LoadStatus.loaded;
    } catch (_) {
      _status = LoadStatus.error;
      _errorMessage = 'Не вдалося завантажити кошторис';
    }
    notifyListeners();
  }

  Future<bool> add(EstimateItem item) => _save(() async {
    final created = await _repository.addEstimateItem(item);
    _items = [..._items, created];
  });

  Future<bool> update(EstimateItem item) => _save(() async {
    await _repository.updateEstimateItem(item);
    _items = [for (final e in _items) e.id == item.id ? item : e];
  });

  Future<bool> delete(String id) => _save(() async {
    await _repository.deleteEstimateItem(id);
    _items = _items.where((e) => e.id != id).toList();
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
