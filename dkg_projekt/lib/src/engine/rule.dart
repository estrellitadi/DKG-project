import 'specifications/specification.dart';
import 'strategies/reallocation_strategy.dart';

/// Правило перераспределения бюджета.
///
/// Композирует условие ([ISpecification]) и действие
/// ([IReallocationStrategy]) в единое правило вида
/// «Если X, то Y». Каждое правило имеет приоритет:
/// чем меньше число, тем выше приоритет обработки
/// (реализация паттерна Chain of Responsibility, п. 5 задания).
///
/// Пример: правило «Если лимит "Здоровье" превышен,
/// то взять 3000₽ из "Развлечений"» состоит из:
///   - spec = LimitExceededSpec (условие)
///   - strategy = TakeFromSourceStrategy(sourceName: 'Развлечения')
///   - priority = 1 (высокий приоритет)
class Rule {
  final int id;
  final int priority;
  final ISpecification spec;
  final IReallocationStrategy strategy;
  final String description;

  const Rule({
    required this.id,
    required this.priority,
    required this.spec,
    required this.strategy,
    required this.description,
  });

  /// Проверяет, выполнено ли условие правила для данной категории.
  ///
  /// Делегирует проверку объекту [ISpecification].
  /// Возвращает `true`, если правило должно сработать.
  bool evaluate(dynamic category) => spec.isSatisfiedBy(category);

  /// Применяет действие правила к бюджету.
  ///
  /// Делегирует выполнение объекту [IReallocationStrategy].
  void apply(dynamic budget, dynamic category, double amount) {
    strategy.apply(budget, category, amount);
  }

  @override
  String toString() =>
      'Rule(id: $id, priority: $priority, '
      'spec: ${spec.runtimeType}, '
      'strategy: ${strategy.runtimeType}, '
      'description: $description)';
}