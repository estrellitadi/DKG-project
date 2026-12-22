import '../domain/budget.dart';
import '../domain/category.dart';
import '../domain/transaction.dart';
import 'rule.dart';
import 'action_result.dart';

/// Интерфейс издателя событий (паттерн Observer / Subject).
///
/// Движок правил публикует события о перераспределении,
/// а подписчики (каналы оповещений) реагируют на них.
/// Это обеспечивает слабую связность: движок не знает,
/// кто именно получает уведомления (п. 5, 6 задания).
abstract class IEventPublisher {
  void subscribe(INotificationChannel channel);
  void unsubscribe(INotificationChannel channel);
  void publish(BudgetEvent event);
}

/// Интерфейс канала оповещений (паттерн Observer / Observer).
abstract class INotificationChannel {
  void send(BudgetEvent event);
}

/// Событие бюджета — объект, который публикуется движком
/// при срабатывании правила перераспределения.
class BudgetEvent {
  final String type;
  final int categoryId;
  final String categoryName;
  final double balanceAtEvent;
  final double amount;
  final DateTime timestamp;
  final String message;
  const BudgetEvent({
    required this.type,
    required this.categoryId,
    required this.categoryName,
    required this.balanceAtEvent,
    required this.amount,
    required this.timestamp,
    required this.message,
  });

  @override
  String toString() =>
      'BudgetEvent(type: $type, category: $categoryName, '
      'balance: $balanceAtEvent, amount: $amount, message: $message)';
}

/// Движок правил бюджетирования (паттерн Chain of Responsibility + Observer).
///
/// Хранит набор правил, сортирует их по приоритету и обрабатывает
/// транзакции, применяя первое сработавшее правило. После применения
/// правила публикует событие для каналов оповещений.
///
/// Это ядро системы DKG, реализующее автоматическое перераспределение
/// средств согласно заданным пользователем правилам (п. 1.3.2, 5 задания).
class RuleEngine implements IEventPublisher {
  final List<Rule> _rules = [];
  final List<INotificationChannel> _subscribers = [];
  final List<BudgetEvent> _eventLog = [];

  List<Rule> get rules => List.unmodifiable(_rules);
  List<BudgetEvent> get eventLog => List.unmodifiable(_eventLog);

  /// Регистрирует правило в движке.
  void registerRule(Rule rule) {
    _rules.add(rule);
    _sortRulesByPriority();
  }

  /// Сортирует правила по приоритету (меньше число = выше приоритет).
  /// Это реализация паттерна Chain of Responsibility: правила
  /// обрабатываются в порядке приоритета, первое сработавшее
  /// останавливает цепочку (п. 5, 8 задания).
  void _sortRulesByPriority() {
    _rules.sort((a, b) {
      final result = a.priority.compareTo(b.priority);
      return result != 0 ? result : a.id.compareTo(b.id);
    });
  }
  /// Подписывает канал оповещений на события движка.
  @override
  void subscribe(INotificationChannel channel) {
    _subscribers.add(channel);
  }

  /// Отписывает канал оповещений от событий.
  @override
  void unsubscribe(INotificationChannel channel) {
    _subscribers.remove(channel);
  }

  /// Публикует событие всем подписчикам (паттерн Observer).
  @override
  void publish(BudgetEvent event) {
    _eventLog.add(event);
    for (final channel in _subscribers) {
      channel.send(event);
    }
  }

  /// Обрабатывает транзакцию: пересчитывает баланс категории,
  /// проверяет правила по приоритету и применяет первое сработавшее.
  ///
  /// Это основной метод движка, реализующий сценарий из п. 1.3.2:
  /// добавление транзакции → пересчёт → проверка правил → действие →
  /// уведомление.
  ///
  /// Возвращает `true`, если правило сработало, `false` — если нет
  /// (альтернативный поток 4а из п. 1.3.2).
  bool process(Transaction transaction, Category category, Budget budget) {
    // Добавляем транзакцию в категорию (это меняет баланс)
    category.addTransaction(transaction);

    // Перебираем правила по приоритету (Chain of Responsibility)
    for (final rule in _rules) {
      // Проверяем условие правила (Specification)
      if (rule.spec.isSatisfiedBy(category)) {
        // Применяем действие правила (Strategy)
        final amount = category.balance < 0 ? -category.balance : 0.0;
        final result = rule.strategy.apply(budget, category, amount);
        // Публикуем событие только если стратегия реально что-то сделала
        if (result.status != ActionStatus.failed) {
          final event = BudgetEvent(
            type: 'rule_triggered',
            categoryId: category.id,
            categoryName: category.name,
            balanceAtEvent: category.balance,
            amount: amount,
            timestamp: DateTime.now(),
            message: 'Правило "${rule.description}" сработало для '
                'категории "${category.name}"'
                '${result.remainingDeficit > 0 ? " (остаток дефицита: ${result.remainingDeficit.toStringAsFixed(0)} ₽)" : ""}',
          );
          publish(event);
        }
        return result.status != ActionStatus.failed;
      }
    }

    // Ни одно правило не сработало (альтернативный поток 4а)
    return false;
  }

  /// Сбрасывает движок (для тестирования).
  void reset() {
    _rules.clear();
    _subscribers.clear();
    _eventLog.clear();
  }
}