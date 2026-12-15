import '../engine/rule_engine.dart';
import 'user.dart';

/// Запись журнала аудита — неизменяемое событие (п. 6 задания).
class AuditEntry {
  final int id;
  final String action;
  final String? userLogin;
  final String oldValue;
  final String newValue;
  final DateTime date;

  const AuditEntry({
    required this.id,
    required this.action,
    required this.userLogin,
    required this.oldValue,
    required this.newValue,
    required this.date,
  });

  @override
  String toString() =>
      '[$date] $action by ${userLogin ?? "system"}: '
      '$oldValue → $newValue';
}

/// Журнал событий и аудит изменений бюджета (п. 6 задания).
///
/// Реализует класс [AuditLog] с диаграммы классов (Рис. 2.1) И
/// одновременно паттерн **Observer**: подписывается на события
/// движка ([IEventPublisher]) как [INotificationChannel], поэтому
/// каждое срабатывание правила автоматически попадает в журнал.
/// Это связывает аудит с подсистемой оповещений без дублирования кода.
class AuditLog implements INotificationChannel {
  final List<AuditEntry> _entries = [];
  int _counter = 0;

  List<AuditEntry> get entries => List.unmodifiable(_entries);

  /// Реакция на событие движка (паттерн Observer).
  @override
  void send(BudgetEvent event) {
    _append(
      action: 'rule_triggered',
      userLogin: null, // событие генерирует система, не пользователь
      oldValue: event.category.name,
      newValue: '${event.category.balance} (после ${event.type})',
    );
  }

  /// Ручная запись изменения (например, пользователь поменял лимит).
  void record(User? user, String action, String oldV, String newV) {
    _append(
      action: action,
      userLogin: user?.login,
      oldValue: oldV,
      newValue: newV,
    );
  }

  void _append({
    required String action,
    required String? userLogin,
    required String oldValue,
    required String newValue,
  }) {
    _entries.add(AuditEntry(
      id: ++_counter,
      action: action,
      userLogin: userLogin,
      oldValue: oldValue,
      newValue: newValue,
      date: DateTime.now(),
    ));
  }

  /// Фильтрация записей по пользователю (для отчётов, п. 6).
  List<AuditEntry> byUser(String login) =>
      _entries.where((e) => e.userLogin == login).toList();

  @override
  String toString() => 'AuditLog(${_entries.length} entries)';
}