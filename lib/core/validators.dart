/// Валідатори для полів форм (вхід, реєстрація, профіль).
class Validators {
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "Введіть ім'я";
    }
    if (value.trim().length < 2) {
      return "Ім'я має містити щонайменше 2 символи";
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Введіть email';
    }
    final regex = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
    if (!regex.hasMatch(value.trim())) {
      return 'Невірний формат email';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введіть пароль';
    }
    if (value.length < 6) {
      return 'Пароль має містити щонайменше 6 символів';
    }
    return null;
  }

  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Поле обовʼязкове';
    }
    return null;
  }

  /// Перетворює текст у число (приймає і кому, і крапку: "12,5" або "12.5").
  static double? parseNumber(String? value) =>
      double.tryParse((value ?? '').trim().replaceAll(',', '.'));

  /// Число, яке не менше нуля (суми, ціни).
  static String? nonNegativeNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Поле обовʼязкове';
    }
    final number = parseNumber(value);
    if (number == null) {
      return 'Введіть число';
    }
    if (number < 0) {
      return 'Число не може бути відʼємним';
    }
    return null;
  }

  /// Число більше нуля (кількість матеріалу).
  static String? positiveNumber(String? value) {
    final error = nonNegativeNumber(value);
    if (error != null) return error;
    if (parseNumber(value)! == 0) {
      return 'Має бути більше нуля';
    }
    return null;
  }

  /// Відсоток від 0 до 100 (прогрес етапу).
  static String? percent(String? value) {
    final error = nonNegativeNumber(value);
    if (error != null) return error;
    final number = parseNumber(value)!;
    if (number > 100 || number != number.roundToDouble()) {
      return 'Ціле число від 0 до 100';
    }
    return null;
  }
}
