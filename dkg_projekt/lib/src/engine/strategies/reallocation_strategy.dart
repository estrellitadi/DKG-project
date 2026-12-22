import '../../domain/budget.dart';
import '../../domain/category.dart';
import '../action_result.dart';

/// Интерфейс стратегии перераспределения (паттерн Strategy).
abstract class IReallocationStrategy {
  ActionResult apply(Budget budget, Category target, double amount);
}

/// Стратегия «взять из другой категории».
class TakeFromSourceStrategy implements IReallocationStrategy {
  final String sourceName;
  TakeFromSourceStrategy({required this.sourceName});

  @override
  ActionResult apply(Budget budget, Category target, double amount) {
    final source = budget.findByName(sourceName);
    if (source == null || source.balance < amount) {
      return ActionResult.failed(amount);
    }
    source.withdraw(amount);
    target.deposit(amount);
    return ActionResult(
      status: ActionStatus.completed,
      requestedAmount: amount,
      transferredAmount: amount,
      remainingDeficit: 0,
    );
  }
}

/// Стратегия «заморозить категорию» (переход Exceeded → Frozen).
class FreezeCategoryStrategy implements IReallocationStrategy {
  @override
  ActionResult apply(Budget budget, Category target, double amount) {
    target.freezeOnExceeded = true;
    target.deposit(0.0);
    return ActionResult(
      status: ActionStatus.frozen,
      requestedAmount: amount,
      transferredAmount: 0,
      remainingDeficit: amount,
    );
  }
}

/// Стратегия «только уведомить» (без изменения баланса).
class NotifyOnlyStrategy implements IReallocationStrategy {
  @override
  ActionResult apply(Budget budget, Category target, double amount) {
    // эффект достигается публикацией события в RuleEngine
    return ActionResult(
      status: ActionStatus.notified,
      requestedAmount: amount,
      transferredAmount: 0,
      remainingDeficit: amount,
    );
  }
}

/// Умная стратегия: сама выбирает источник по свободному запасу.
/// Не забирает у донора больше, чем его свободный запас выше риск-уровня (20% лимита).
class SmartTakeStrategy implements IReallocationStrategy {
  @override
  ActionResult apply(Budget budget, Category target, double amount) {
    // 1. Найти категории с запасом (не целевая и баланс > 20% лимита)
    final candidates = budget.categories
        .where((c) => c.id != target.id && c.balance > c.limit * 0.2 && !c.isFrozen)
        .toList();
    if (candidates.isEmpty) return ActionResult.failed(amount);

    // 2. Сортировка по убыванию свободного запаса
    candidates.sort((a, b) =>
        (b.balance - b.limit * 0.2).compareTo(a.balance - a.limit * 0.2));

    // 3. Каскадное покрытие с защитой доноров
    var remaining = amount;
    var transferred = 0.0;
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
      transferred += take;
    }

    return ActionResult(
      status: transferred >= amount ? ActionStatus.completed : ActionStatus.partial,
      requestedAmount: amount,
      transferredAmount: transferred,
      remainingDeficit: remaining,
    );
  }
}