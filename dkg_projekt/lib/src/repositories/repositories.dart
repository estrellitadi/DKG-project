import '../domain/category.dart';
import '../domain/transaction.dart';
import '../engine/rule.dart';
import '../engine/rule_engine.dart';
import '../security/audit_log.dart';

/// Интерфейс хранилища категорий (паттерн Repository).
///
/// Позволяет заменить конкретную реализацию хранения
/// (SQLite, файл, память) без изменения движка правил.
abstract class ICategoryRepository {
  Future<List<Category>> loadAll();
  Future<void> save(Category category);
  Future<void> delete(int id);
}

/// Интерфейс хранилища транзакций.
abstract class ITransactionRepository {
  Future<List<Transaction>> loadByCategory(int categoryId);
  Future<void> save(Transaction transaction);
}

/// Интерфейс хранилища правил.
abstract class IRuleRepository {
  Future<List<Rule>> loadAll();
  Future<void> save(Rule rule);
  Future<void> delete(int id);
}

/// Интерфейс хранилища событий движка.
abstract class IEventRepository {
  Future<List<BudgetEvent>> loadAll();
  Future<void> save(BudgetEvent event);
}

/// Интерфейс хранилища записей аудита.
abstract class IAuditRepository {
  Future<List<AuditEntry>> loadAll();
  Future<void> save(AuditEntry entry);
}