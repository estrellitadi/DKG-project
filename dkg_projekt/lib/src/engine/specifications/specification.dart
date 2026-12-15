import '../../domain/category.dart';

/// Интерфейс спецификации (паттерн Specification).
///
/// Определяет условие «если X» для правила перераспределения.
/// Каждая конкретная спецификация проверяет одно условие
/// (превышение лимита, низкий баланс, зона риска).
///
/// Преимущество: новые условия добавляются без изменения
/// кода движка правил (принцип открытости/закрытости, п. 2 задания).
abstract class ISpecification {
  /// Проверяет, выполнено ли условие для данной категории.
  ///
  /// Возвращает `true`, если условие сработало (например, лимит превышен),
  /// и `false` в противном случае.
  bool isSatisfiedBy(Category category);
}

/// Спецификация: лимит категории превышен (баланс < 0).
///
/// Используется в правилах перераспределения: если условие выполнено,
/// движок применяет стратегию (взять из другой категории, заморозить и т.д.).
class LimitExceededSpec implements ISpecification {
  @override
  bool isSatisfiedBy(Category category) => category.isExceeded;
}

/// Спецификация: баланс категории опустился ниже порога риска
/// (0 ≤ баланс < 20% лимита).
///
/// Используется для отправки предупреждений пользователю
/// до фактического превышения лимита.
class LowBalanceSpec implements ISpecification {
  @override
  bool isSatisfiedBy(Category category) {
    final balance = category.balance;
    final limit = category.limit;
    return balance >= 0 && balance < limit * 0.2;
  }
}

/// Спецификация: категория находится в зоне риска
/// (баланс < 20% лимита, но ≥ 0).
///
/// Альтернативное название для LowBalanceSpec — используется
/// в правилах, где важно подчеркнуть именно «риск», а не «низкий баланс».
class RiskSpec implements ISpecification {
  @override
  bool isSatisfiedBy(Category category) {
    final balance = category.balance;
    final limit = category.limit;
    return balance >= 0 && balance < limit * 0.2;
  }
}