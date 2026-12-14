import 'dart:typed_data';

import '../../models/estimate_item.dart';
import '../../models/material_item.dart';
import '../../models/stage.dart';
import 'estimate_repository.dart';
import 'materials_repository.dart';
import 'stages_repository.dart';
import 'storage_repository.dart';

/// Тестові реалізації репозиторіїв (без Firebase та інтернету).
/// Використовуються в unit-тестах провайдерів (test/widget_test.dart).
/// Future.delayed імітує мережевий запит.
const _delay = Duration(milliseconds: 10);
int _nextId = 100;
String _newId(String prefix) => '$prefix${_nextId++}';

class MockStagesRepository implements StagesRepository {
  final List<Stage> _stages = [
    const Stage(
      id: 's1',
      name: 'Демонтаж',
      status: StageStatus.done,
      progress: 100,
      description: 'Зняття старої плитки, шпалер і підлоги.',
    ),
    const Stage(
      id: 's2',
      name: 'Електропроводка',
      status: StageStatus.inProgress,
      progress: 60,
      description: 'Заміна проводки та розеток у всіх кімнатах.',
    ),
    const Stage(
      id: 's3',
      name: 'Вирівнювання стін',
      status: StageStatus.planned,
      progress: 0,
      description: 'Штукатурка та шпаклівка стін під фарбування.',
    ),
  ];

  @override
  Future<List<Stage>> getStages() async {
    await Future.delayed(_delay);
    return List.of(_stages);
  }

  @override
  Future<Stage> addStage(Stage stage) async {
    await Future.delayed(_delay);
    final created = stage.copyWith(id: _newId('s'));
    _stages.add(created);
    return created;
  }

  @override
  Future<void> updateStage(Stage stage) async {
    await Future.delayed(_delay);
    final index = _stages.indexWhere((s) => s.id == stage.id);
    if (index != -1) _stages[index] = stage;
  }

  @override
  Future<void> deleteStage(String id) async {
    await Future.delayed(_delay);
    _stages.removeWhere((s) => s.id == id);
  }
}

class MockEstimateRepository implements EstimateRepository {
  final List<EstimateItem> _items = [
    const EstimateItem(
      id: 'e1',
      category: 'Матеріали',
      planned: 45000,
      actual: 38000,
    ),
    const EstimateItem(
      id: 'e2',
      category: 'Робота майстрів',
      planned: 60000,
      actual: 22000,
    ),
    const EstimateItem(
      id: 'e3',
      category: 'Сантехніка',
      planned: 15000,
      actual: 0,
    ),
  ];

  @override
  Future<List<EstimateItem>> getEstimate() async {
    await Future.delayed(_delay);
    return List.of(_items);
  }

  @override
  Future<EstimateItem> addEstimateItem(EstimateItem item) async {
    await Future.delayed(_delay);
    final created = item.copyWith(id: _newId('e'));
    _items.add(created);
    return created;
  }

  @override
  Future<void> updateEstimateItem(EstimateItem item) async {
    await Future.delayed(_delay);
    final index = _items.indexWhere((e) => e.id == item.id);
    if (index != -1) _items[index] = item;
  }

  @override
  Future<void> deleteEstimateItem(String id) async {
    await Future.delayed(_delay);
    _items.removeWhere((e) => e.id == id);
  }
}

class MockMaterialsRepository implements MaterialsRepository {
  final List<MaterialItem> _items = [
    const MaterialItem(
      id: 'm1',
      name: 'Ламінат',
      quantity: 42,
      unit: 'м²',
      price: 520,
      isBought: true,
    ),
    const MaterialItem(
      id: 'm2',
      name: 'Грунтовка',
      quantity: 6,
      unit: 'відер',
      price: 340,
      isBought: true,
    ),
    const MaterialItem(
      id: 'm3',
      name: 'Розетки',
      quantity: 14,
      unit: 'шт',
      price: 85,
      isBought: false,
    ),
  ];

  @override
  Future<List<MaterialItem>> getMaterials() async {
    await Future.delayed(_delay);
    return List.of(_items);
  }

  @override
  Future<MaterialItem> addMaterial(MaterialItem item) async {
    await Future.delayed(_delay);
    final created = item.copyWith(id: _newId('m'));
    _items.add(created);
    return created;
  }

  @override
  Future<void> updateMaterial(MaterialItem item) async {
    await Future.delayed(_delay);
    final index = _items.indexWhere((m) => m.id == item.id);
    if (index != -1) _items[index] = item;
  }

  @override
  Future<void> deleteMaterial(String id) async {
    await Future.delayed(_delay);
    _items.removeWhere((m) => m.id == id);
  }
}

/// "Сховище" в пам'яті: повертає фейкові URL і запам'ятовує видалені.
class MockFileStorageRepository implements FileStorageRepository {
  final List<String> uploaded = [];
  final List<String> deleted = [];

  @override
  Future<String> uploadStagePhoto({
    required String stageId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    await Future.delayed(_delay);
    final url =
        'https://example.com/stages/$stageId/${uploaded.length}_$fileName';
    uploaded.add(url);
    return url;
  }

  @override
  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
  }) async {
    await Future.delayed(_delay);
    final url = 'https://example.com/avatar/$fileName';
    uploaded.add(url);
    return url;
  }

  @override
  Future<void> deleteByUrl(String url) async {
    await Future.delayed(_delay);
    deleted.add(url);
  }
}
