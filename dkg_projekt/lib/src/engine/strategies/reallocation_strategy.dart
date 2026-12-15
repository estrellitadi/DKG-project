import '../../domain/budget.dart';
import '../../domain/category.dart';

/// Интерфейс стратегии перераспределения (паттерн Strategy).
abstract class IReallocationStrategy {
  void apply(Budget budget, Category target, double amount);
}

/// Стратегия «взять из другой категории».
class TakeFromSourceStrategy implements IReallocationStrategy {
  final String sourceName;
  TakeFromSourceStrategy({required this.sourceName});

  @override
  void apply(Budget budget, Category target, double amount) {
    final source = budget.findByName(sourceName);
    if (source == null || source.balance < amount) return;
    source.withdraw(amount);
    target.deposit(amount);
  }
}

/// Стратегия «заморозить категорию» (переход Exceeded → Frozen).
class FreezeCategoryStrategy implements IReallocationStrategy {
  @override
  void apply(Budget budget, Category target, double amount) {
    target.freezeOnExceeded = true;
    target.deposit(0.0);
  }
}

/// Стратегия «только уведомить» (без изменения баланса).
class NotifyOnlyStrategy implements IReallocationStrategy {
  @override
  void apply(Budget budget, Category target, double amount) {
    // эффект достигается публикацией события в RuleEngine
  }
}

/// Умная стратегия: сама выбирает источник по свободному запасу.
/// Не забирает у донора больше, чем его свободный запас выше риск-уровня (20% лимита).
class SmartTakeStrategy implements IReallocationStrategy {
  @override
  void apply(Budget budget, Category target, double amount) {
    // 1. Найти категории с запасом (не целевая и баланс > 20% лимита)
    final candidates = budget.categories
        .where((c) => c.id != target.id && c.balance > c.limit * 0.2)
        .toList();
    if (candidates.isEmpty) return;

    // 2. Сортировка по убыванию свободного запаса
    candidates.sort((a, b) => 
      (b.balance - b.limit * 0.2).compareTo(a.balance - a.limit * 0.2));

    // 3. Каскадное покрытие с защитой доноров
    var remaining = amount;
    for (final source in candidates) {
      if (remaining <= 0) break;
      
      // Свободный запас = баланс минус риск-порог (20% лимита)
      final free = source.balance - source.limit * 0.2;
      if (free <= 0) continue;
      
      // Берём не больше, чем нужно, и не больше, чем есть свободного
      final take = remaining <= free ? remaining : free;
      if (take <= 0) continue;
      
      source.withdraw(take);
      target.deposit(take);
      remaining -= take;
    }
  }
}