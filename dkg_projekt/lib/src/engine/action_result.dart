/// Результат выполнения стратегии перераспределения.
///
/// Движок использует этот объект, чтобы отличить успешное
/// перераспределение от частичного или невозможного.
enum ActionStatus {
  completed,   // полное покрытие дефицита
  partial,     // частичное покрытие
  failed,      // действие не выполнено (нет доноров и т.д.)
  notified,    // только уведомление без переноса
  frozen,      // категория заморожена
}

class ActionResult {
  final ActionStatus status;
  final double requestedAmount;
  final double transferredAmount;
  final double remainingDeficit;
  const ActionResult({
    required this.status,
    required this.requestedAmount,
    required this.transferredAmount,
    required this.remainingDeficit,
  });

  /// Удобный конструктор для «ничего не сделано».
  factory ActionResult.failed(double requested) => ActionResult(
        status: ActionStatus.failed,
        requestedAmount: requested,
        transferredAmount: 0,
        remainingDeficit: requested,
      );
}