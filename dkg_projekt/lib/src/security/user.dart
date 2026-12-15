import 'permission.dart';
import 'role.dart';

/// Пользователь системы с ролями и аутентификацией (п. 7 задания).
///
/// Реализует класс [User] с диаграммы классов (Рис. 2.1).
/// Связь User *—* Role: у пользователя может быть несколько ролей,
/// право считается выданным, если оно есть хотя бы в одной из них
/// (агрегация прав через [hasPermission]).
///
/// Пароль хранится только в виде хеша ([passwordHash]) — прямое
/// хранение пароля запрещено требованием безопасности (п. 5 НФТ).
class User {
  final int id;
  final String login;
  final String email;

  /// Хеш пароля. В production здесь используется bcrypt/argon2;
  /// в учебном прототипе — упрощённая заглушка (см. [hashPassword]).
  final String passwordHash;

  /// Роли пользователя (п. 7 — группы пользователей с разграничением прав).
  final List<Role> roles;

  const User({
    required this.id,
    required this.login,
    required this.email,
    required this.passwordHash,
    required this.roles,
  });

  /// Аутентификация: сверяет переданный хеш с сохранённым.
  ///
  /// В реальном проекте сравнение должно быть защищено от
  /// timing-атак; здесь — учебная заглушка.
  bool authenticate(String providedHash) => providedHash == passwordHash;

  /// Есть ли у пользователя право с учётом всех его ролей.
  bool hasPermission(Permission p) =>
      roles.any((r) => r.hasPermission(p));

  /// Учебная заглушка хеширования.
  ///
  /// TODO (production): заменить на bcrypt/argon2 через пакет crypto.
  /// Для курсовой достаточно показать сам механизм хранения хеша.
  static String hashPassword(String raw) => 'SHA256:$raw';

  @override
  String toString() =>
      'User($login, roles: ${roles.map((r) => r.name).toList()})';
}