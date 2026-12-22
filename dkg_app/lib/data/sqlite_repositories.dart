import 'package:dkg_projekt/dkg_projekt.dart';
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'database.dart';

/// SQLite-реализация хранилища категорий.
class SqliteCategoryRepository implements ICategoryRepository {
  @override
  Future<List<Category>> loadAll() async {
    final db = await AppDatabase.database;
    final maps = await db.query('categories');
    return maps.map((map) {
      final c = Category(
        id: map['id'] as int,
        name: map['name'] as String,
        limit: (map['limit'] as num).toDouble(),
        initialBalance: (map['balance'] as num).toDouble(),
        freezeOnExceeded: map['freeze_on_exceeded'] == 1,
      );
      return c;
    }).toList();
  }

  @override
  Future<void> save(Category category) async {
    final db = await AppDatabase.database;
    await db.insert(
      'categories',
      {
        'id': category.id,
        'name': category.name,
        'limit': category.limit,
        'balance': category.balance,
        'freeze_on_exceeded': category.freezeOnExceeded ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await AppDatabase.database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}

/// SQLite-реализация хранилища транзакций.
class SqliteTransactionRepository implements ITransactionRepository {
  @override
  Future<List<Transaction>> loadByCategory(int categoryId) async {
    final db = await AppDatabase.database;
    final maps = await db.query(
      'transactions',
      where: 'category_id = ?',
      whereArgs: [categoryId],
      orderBy: 'date ASC',
    );
    return maps.map((map) {
      return Transaction(
        id: map['id'] as int,
        amount: (map['amount'] as num).toDouble(),
        date: DateTime.parse(map['date'] as String),
        description: map['description'] as String,
      );
    }).toList();
  }

  @override
  Future<void> save(Transaction transaction) async {
    // Транзакции сохраняются через CategoryRepository (вместе с категорией)
    // Этот метод оставлен для совместимости с интерфейсом
  }
}

/// SQLite-реализация хранилища правил.
class SqliteRuleRepository implements IRuleRepository {
  @override
  Future<List<Rule>> loadAll() async {
    final db = await AppDatabase.database;
    final maps = await db.query('rules', where: 'enabled = 1');
    return maps.map((map) {
      final spec = _createSpec(map['spec_type'] as String);
      final strategy = _createStrategy(
        map['strategy_type'] as String,
        map['source_name'] as String?,
      );
      return Rule(
        id: map['id'] as int,
        priority: map['priority'] as int,
        spec: spec,
        strategy: strategy,
        description: map['description'] as String,
      );
    }).toList();
  }

  @override
  Future<void> save(Rule rule) async {
    final db = await AppDatabase.database;
    await db.insert(
      'rules',
      {
        'id': rule.id,
        'priority': rule.priority,
        'spec_type': rule.spec.runtimeType.toString(),
        'strategy_type': rule.strategy.runtimeType.toString(),
        'source_name': rule.strategy is TakeFromSourceStrategy
            ? (rule.strategy as TakeFromSourceStrategy).sourceName
            : null,
        'description': rule.description,
        'enabled': 1,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await AppDatabase.database;
    await db.delete('rules', where: 'id = ?', whereArgs: [id]);
  }

  ISpecification _createSpec(String type) {
    switch (type) {
      case 'LimitExceededSpec':
        return LimitExceededSpec();
      case 'LowBalanceSpec':
        return LowBalanceSpec();
      case 'RiskSpec':
        return RiskSpec();
      case 'CategoryIdSpec':
        return CategoryIdSpec(0); // Заглушка, нужно сохранять categoryId
      default:
        return LimitExceededSpec();
    }
  }

  IReallocationStrategy _createStrategy(String type, String? sourceName) {
    switch (type) {
      case 'TakeFromSourceStrategy':
        return TakeFromSourceStrategy(sourceName: sourceName ?? '');
      case 'FreezeCategoryStrategy':
        return FreezeCategoryStrategy();
      case 'NotifyOnlyStrategy':
        return NotifyOnlyStrategy();
      case 'SmartTakeStrategy':
        return SmartTakeStrategy();
      default:
        return SmartTakeStrategy();
    }
  }
}

/// SQLite-реализация хранилища событий.
class SqliteEventRepository implements IEventRepository {
  @override
  Future<List<BudgetEvent>> loadAll() async {
    final db = await AppDatabase.database;
    final maps = await db.query('events', orderBy: 'timestamp DESC');
    return maps.map((map) {
      return BudgetEvent(
        type: map['type'] as String,
        categoryId: map['category_id'] as int,
        categoryName: map['category_name'] as String,
        balanceAtEvent: (map['balance_at_event'] as num).toDouble(),
        amount: (map['amount'] as num).toDouble(),
        timestamp: DateTime.parse(map['timestamp'] as String),
        message: map['message'] as String,
      );
    }).toList();
  }

  @override
  Future<void> save(BudgetEvent event) async {
    final db = await AppDatabase.database;
    await db.insert('events', {
      'type': event.type,
      'category_id': event.categoryId,
      'category_name': event.categoryName,
      'balance_at_event': event.balanceAtEvent,
      'amount': event.amount,
      'timestamp': event.timestamp.toIso8601String(),
      'message': event.message,
    });
  }
}

/// SQLite-реализация хранилища аудита.
class SqliteAuditRepository implements IAuditRepository {
  @override
  Future<List<AuditEntry>> loadAll() async {
    final db = await AppDatabase.database;
    final maps = await db.query('audit_entries', orderBy: 'date DESC');
    return maps.map((map) {
      return AuditEntry(
        id: map['id'] as int,
        action: map['action'] as String,
        userLogin: map['user_login'] as String?,
        oldValue: map['old_value'] as String,
        newValue: map['new_value'] as String,
        date: DateTime.parse(map['date'] as String),
      );
    }).toList();
  }

  @override
  Future<void> save(AuditEntry entry) async {
    final db = await AppDatabase.database;
    await db.insert('audit_entries', {
      'action': entry.action,
      'user_login': entry.userLogin,
      'old_value': entry.oldValue,
      'new_value': entry.newValue,
      'date': entry.date.toIso8601String(),
    });
  }
}