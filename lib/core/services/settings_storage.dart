import 'package:shared_preferences/shared_preferences.dart';

/// Локальне сховище налаштувань користувача на пристрої (SharedPreferences).
/// Зберігає вибрані фільтри й сортування, щоб після перезапуску
/// застосунку вони залишались такими самими.
class SettingsStorage {
  static const _stagesFilterKey = 'stages_filter';
  static const _materialsHideBoughtKey = 'materials_hide_bought';
  static const _materialsSortKey = 'materials_sort';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Фільтр етапів за статусом ('all', 'planned', 'inProgress', 'done').
  Future<String> getStagesFilter() async =>
      (await _prefs).getString(_stagesFilterKey) ?? 'all';

  Future<void> setStagesFilter(String value) async =>
      (await _prefs).setString(_stagesFilterKey, value);

  /// Чи ховати вже куплені матеріали.
  Future<bool> getMaterialsHideBought() async =>
      (await _prefs).getBool(_materialsHideBoughtKey) ?? false;

  Future<void> setMaterialsHideBought(bool value) async =>
      (await _prefs).setBool(_materialsHideBoughtKey, value);

  /// Сортування матеріалів ('name', 'total').
  Future<String> getMaterialsSort() async =>
      (await _prefs).getString(_materialsSortKey) ?? 'name';

  Future<void> setMaterialsSort(String value) async =>
      (await _prefs).setString(_materialsSortKey, value);
}
