abstract final class Validators {
  static String? name(String? value) =>
      value == null || value.trim().isEmpty ? 'Вкажіть ім’я' : null;
  static String? email(String? value) =>
      value == null ||
          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
      ? 'Вкажіть коректну пошту'
      : null;
  static String? requiredPassword(String? value) =>
      value == null || value.isEmpty ? 'Вкажіть пароль' : null;
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Вкажіть пароль';
    return value.length < 6 ? 'Мінімум 6 символів' : null;
  }
}
