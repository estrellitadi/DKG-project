import 'permission.dart';

/// Роль пользователя — именованный набор прав (п. 7 задания).
///
/// Реализует класс [Role] с диаграммы классов (Рис. 2.1).
/// Связь Role *—* Permission реализована через [Set<Permission>]:
/// множество гарантирует отсутствие дубликатов прав и даёт
/// O(1) проверку [hasPermission].
///
/// Готовые роли-шаблоны вынесены в статические константы —
/// это форма паттерна «прототип»/фабрики: не нужно каждый раз
/// вручную перечислять права (п. 2 задания — обоснование решения).
class Role {
  final String name;
  final Set<Permission> permissions;

  const Role({required this.name, required this.permissions});

  /// Владелец бюджета: полный доступ.
  static const owner = Role(
    name: 'owner',
    permissions: {
      Permission.manageRules,
      Permission.viewBudget,
      Permission.editLimits,
      Permission.receiveAlerts,
    },
  );

  /// Второй член семьи: только просмотр и уведомления.
  static const member = Role(
    name: 'member',
    permissions: {Permission.viewBudget, Permission.receiveAlerts},
  );

  /// Наблюдатель: только просмотр (например, для отчётности).
  static const viewer = Role(
    name: 'viewer',
    permissions: {Permission.viewBudget},
  );

  /// Проверка права (п. 8 задания — разграничение доступа).
  bool hasPermission(Permission p) => permissions.contains(p);

  @override
  String toString() => 'Role($name, ${permissions.length} perms)';
}