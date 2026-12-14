import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apartment_repair_planner/core/services/mock_repositories.dart';
import 'package:apartment_repair_planner/core/services/settings_storage.dart';
import 'package:apartment_repair_planner/core/validators.dart';
import 'package:apartment_repair_planner/models/material_item.dart';
import 'package:apartment_repair_planner/models/stage.dart';
import 'package:apartment_repair_planner/providers/estimate_provider.dart';
import 'package:apartment_repair_planner/providers/load_status.dart';
import 'package:apartment_repair_planner/providers/materials_provider.dart';
import 'package:apartment_repair_planner/providers/stages_provider.dart';

/// Тести бізнес-логіки: провайдери перевіряються з тестовим репозиторієм,
/// без інтернету та Firebase — це перевага інтерфейсів репозиторіїв.
void main() {
  setUp(() {
    // Порожнє "сховище" SharedPreferences для кожного тесту.
    SharedPreferences.setMockInitialValues({});
  });

  test('StagesProvider завантажує, додає, редагує та видаляє етапи', () async {
    final provider = StagesProvider(
      MockStagesRepository(),
      MockFileStorageRepository(),
      SettingsStorage(),
    );
    expect(provider.status, LoadStatus.initial);

    await provider.load();
    expect(provider.status, LoadStatus.loaded);
    expect(provider.stages.length, 3);

    await provider.add(
      const Stage(
        id: '',
        name: 'Фарбування',
        status: StageStatus.planned,
        progress: 0,
      ),
    );
    expect(provider.stages.length, 4);
    final added = provider.stages.last;
    expect(added.name, 'Фарбування');

    await provider.update(added.copyWith(progress: 50));
    expect(provider.byId(added.id)!.progress, 50);

    await provider.delete(added.id);
    expect(provider.byId(added.id), isNull);
  });

  test('Фільтр етапів зберігається в SharedPreferences', () async {
    final storage = SettingsStorage();
    final provider = StagesProvider(
      MockStagesRepository(),
      MockFileStorageRepository(),
      storage,
    );
    await provider.load();

    await provider.setFilter(StageStatus.done.name);
    expect(provider.stages.every((s) => s.status == StageStatus.done), isTrue);

    // Новий провайдер (як після перезапуску) підхоплює збережений фільтр.
    final restored = StagesProvider(
      MockStagesRepository(),
      MockFileStorageRepository(),
      storage,
    );
    await restored.load();
    expect(restored.filter, StageStatus.done.name);
  });

  test('StagesProvider додає та видаляє фото етапу через сховище', () async {
    final storage = MockFileStorageRepository();
    final provider = StagesProvider(
      MockStagesRepository(),
      storage,
      SettingsStorage(),
    );
    await provider.load();

    final ok = await provider.addPhoto(
      stageId: 's1',
      bytes: Uint8List.fromList([1, 2, 3]),
      fileName: 'wall.jpg',
    );
    expect(ok, isTrue);
    expect(provider.isUploadingPhoto, isFalse);
    final url = provider.byId('s1')!.photoUrls.single;
    expect(storage.uploaded, [url]);

    await provider.removePhoto(stageId: 's1', url: url);
    expect(provider.byId('s1')!.photoUrls, isEmpty);
    expect(storage.deleted, [url]);
  });

  test('Видалення етапу видаляє і його фото зі сховища', () async {
    final storage = MockFileStorageRepository();
    final provider = StagesProvider(
      MockStagesRepository(),
      storage,
      SettingsStorage(),
    );
    await provider.load();
    await provider.addPhoto(
      stageId: 's2',
      bytes: Uint8List.fromList([1]),
      fileName: 'a.png',
    );
    final url = provider.byId('s2')!.photoUrls.single;

    await provider.delete('s2');
    expect(provider.byId('s2'), isNull);
    expect(storage.deleted, [url]);
  });

  test('Моделі серіалізуються у Map для Firestore і назад', () {
    const stage = Stage(
      id: 'x',
      name: 'Плитка',
      status: StageStatus.inProgress,
      progress: 40,
      photoUrls: ['u1'],
    );
    final restored = Stage.fromMap('x', stage.toMap());
    expect(restored.name, 'Плитка');
    expect(restored.status, StageStatus.inProgress);
    expect(restored.photoUrls, ['u1']);

    // Firestore повертає числа як int, якщо дробової частини немає.
    final material = MaterialItem.fromMap('m', {
      'name': 'Клей',
      'quantity': 3,
      'unit': 'мішків',
      'price': 250,
      'isBought': false,
    });
    expect(material.total, 750);
  });

  test('EstimateProvider рахує підсумки', () async {
    final provider = EstimateProvider(MockEstimateRepository());
    await provider.load();
    expect(provider.totalPlanned, 120000);
    expect(provider.totalActual, 60000);
    expect(provider.totalDifference, 60000);
  });

  test('MaterialsProvider: позначити купленим і сховати куплені', () async {
    final provider = MaterialsProvider(
      MockMaterialsRepository(),
      SettingsStorage(),
    );
    await provider.load();
    expect(provider.boughtCount, 2);

    final notBought = provider.materials.firstWhere((m) => !m.isBought);
    await provider.toggleBought(notBought);
    expect(provider.boughtCount, 3);

    await provider.setHideBought(true);
    expect(provider.materials, isEmpty);
  });

  test('MaterialItem рахує суму', () {
    const item = MaterialItem(
      id: '1',
      name: 'Ламінат',
      quantity: 42,
      unit: 'м²',
      price: 520,
      isBought: false,
    );
    expect(item.total, 21840);
  });

  test('Валідатори чисел', () {
    expect(Validators.nonNegativeNumber(''), isNotNull);
    expect(Validators.nonNegativeNumber('abc'), isNotNull);
    expect(Validators.nonNegativeNumber('-5'), isNotNull);
    expect(Validators.nonNegativeNumber('12,5'), isNull);
    expect(Validators.positiveNumber('0'), isNotNull);
    expect(Validators.percent('101'), isNotNull);
    expect(Validators.percent('60'), isNull);
  });
}
