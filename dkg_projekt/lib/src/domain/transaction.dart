/// Транзакция — факт совершения финансовой операции
/// в рамках категории бюджета.
///
/// Является неизменяемым значением (value object):
/// после создания транзакция не редактируется,
/// а при необходимости корректировки создаётся новая
/// с пометкой о связи с исходной.
class Transaction {
  final int id;
  final double amount;
  final DateTime date;
  final String description;

  const Transaction({
    required this.id,
    required this.amount,
    required this.date,
    required this.description,
  });

  /// Положительная сумма означает доход,
  /// отрицательная — расход.
  bool get isExpense => amount < 0;

  @override
  String toString() =>
      'Transaction(id: $id, amount: $amount, '
      'date: $date, description: $description)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Transaction &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}