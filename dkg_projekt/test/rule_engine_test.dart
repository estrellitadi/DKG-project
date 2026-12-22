import 'package:test/test.dart';
import 'package:dkg_projekt/dkg_projekt.dart';


void main() {
  group('State', () {
    test('Normal -> Risk при балансе < 20% лимита', () {
      final c = Category(id: 1, name: 'Еда', limit: 1000, initialBalance: 1000);
      expect(c.state.name, 'Normal');
      c.addTransaction(Transaction(id: 1, amount: -850, date: DateTime.now(), description: 'тест'));
      expect(c.state.name, 'Risk');
    });

    test('Risk -> Exceeded при балансе < 0', () {
      final c = Category(id: 1, name: 'Еда', limit: 1000, initialBalance: 1000);
      c.addTransaction(Transaction(id: 1, amount: -1100, date: DateTime.now(), description: 'тест'));
      expect(c.state.name, 'Exceeded');
    });

    test('Exceeded -> Frozen при freezeOnExceeded = true', () {
      final c = Category(id: 1, name: 'Еда', limit: 1000, initialBalance: 1000, freezeOnExceeded: true);
      c.addTransaction(Transaction(id: 1, amount: -1100, date: DateTime.now(), description: 'тест'));
      expect(c.state.name, 'Frozen');
      expect(c.isFrozen, true);
    });

    test('Frozen блокирует новые транзакции', () {
      final c = Category(id: 1, name: 'Еда', limit: 1000, initialBalance: 1000, freezeOnExceeded: true);
      c.addTransaction(Transaction(id: 1, amount: -1100, date: DateTime.now(), description: 'тест'));
      expect(() => c.addTransaction(Transaction(id: 2, amount: -100, date: DateTime.now(), description: 'тест')),
          throwsA(isA<StateError>()));
    });

    test('unfreeze пересчитывает состояние по фактическому балансу (Exceeded)', () {
      final c = Category(id: 1, name: 'Еда', limit: 1000, initialBalance: 1000, freezeOnExceeded: true);
      c.addTransaction(Transaction(id: 1, amount: -1100, date: DateTime.now(), description: 'тест'));
      // баланс = -100 → после разморозки состояние должно быть Exceeded, а не Normal
      c.unfreeze();
      expect(c.state.name, 'Exceeded');
    });

    test('unfreeze возвращает в Normal при положительном балансе', () {
      final c = Category(id: 1, name: 'Еда', limit: 1000, initialBalance: 1000, freezeOnExceeded: true);
      c.addTransaction(Transaction(id: 1, amount: -1100, date: DateTime.now(), description: 'тест'));
      c.deposit(1500); // баланс = 400 > 20% лимита (200) → зона Normal
      c.unfreeze();
      expect(c.state.name, 'Normal');
    });
  });

  group('RuleEngine', () {
    late Budget budget;
    late Category health, fun, transport;
    late RuleEngine engine;

    setUp(() {
      budget = Budget(id: 1, name: 'Тест', period: DateTime(2026, 12));
      health = Category(id: 1, name: 'Здоровье', limit: 0, initialBalance: 0);
      fun = Category(id: 2, name: 'Развлечения', limit: 5000, initialBalance: 5000);
      transport = Category(id: 3, name: 'Транспорт', limit: 1000, initialBalance: 1000);
      budget..addCategory(health)..addCategory(fun)..addCategory(transport);
      engine = RuleEngine();
    });

    test('TakeFromSourceStrategy перераспределяет средства', () {
      engine.registerRule(Rule(
        id: 1, priority: 1,
        spec: LimitExceededSpec(),
        strategy: TakeFromSourceStrategy(sourceName: 'Развлечения'),
        description: 'тест',
      ));
      final tx = Transaction(id: 1, amount: -3000, date: DateTime.now(), description: 'лекарства');
      final ok = engine.process(tx, health, budget);
      expect(ok, true);
      expect(health.balance, 0.0);
      expect(fun.balance, 2000.0);
    });

    test('FreezeCategoryStrategy замораживает категорию', () {
      engine.registerRule(Rule(
        id: 1, priority: 1,
        spec: LimitExceededSpec(),
        strategy: FreezeCategoryStrategy(),
        description: 'тест',
      ));
      engine.process(Transaction(id: 1, amount: -2000, date: DateTime.now(), description: 'тест'), transport, budget);
      expect(transport.isFrozen, true);
    });

    test('правила обрабатываются по приоритету (Chain of Responsibility)', () {
      var firstFired = '';
      engine
        ..registerRule(Rule(id: 1, priority: 10,
            spec: LimitExceededSpec(),
            strategy: _CaptureStrategy('low'),
            description: 'low'))
        ..registerRule(Rule(id: 2, priority: 1,
            spec: LimitExceededSpec(),
            strategy: _CaptureStrategy('high'),
            description: 'high'));
      engine.process(Transaction(id: 1, amount: -100, date: DateTime.now(), description: 'тест'), health, budget);
      // health начинается с 0, транзакция -100 делает -100 → exceeds
      // должно сработать правило с priority=1 (high)
      // но health уже exceeded до транзакции? проверим через событие
      final events = engine.eventLog;
      if (events.isNotEmpty) {
        firstFired = events.first.message;
      }
      expect(firstFired, contains('high'));
    });

    test('NotifyOnlyStrategy не меняет баланс', () {
      engine.registerRule(Rule(
        id: 1, priority: 1,
        spec: LowBalanceSpec(),
        strategy: NotifyOnlyStrategy(),
        description: 'тест',
      ));
      final food = Category(id: 4, name: 'Продукты', limit: 10000, initialBalance: 10000);
      budget.addCategory(food);
      engine.process(Transaction(id: 1, amount: -8500, date: DateTime.now(), description: 'тест'), food, budget);
      expect(food.balance, 1500.0);
    });

        test('CategoryIdSpec срабатывает только для указанной категории', () {
      final food = Category(id: 10, name: 'Продукты', limit: 5000, initialBalance: 5000);
      final transport = Category(id: 20, name: 'Транспорт', limit: 1000, initialBalance: 1000);
      budget.addCategory(food);
      budget.addCategory(transport);

      // Правило: заморозить только Транспорт при превышении
      engine.registerRule(Rule(
        id: 100, priority: 1,
        spec: CategoryIdSpec(20), // только Транспорт
        strategy: FreezeCategoryStrategy(),
        description: 'Заморозить Транспорт',
      ));

      // Превышаем лимит Продуктов — правило НЕ должно сработать
      engine.process(
        Transaction(id: 1, amount: -6000, date: DateTime.now(), description: 'тест'),
        food,
        budget,
      );
      expect(food.isFrozen, false);

      // Превышаем лимит Транспорта — правило ДОЛЖНО сработать
      engine.process(
        Transaction(id: 2, amount: -1500, date: DateTime.now(), description: 'тест'),
        transport,
        budget,
      );
      expect(transport.isFrozen, true);
    });
  });

  group('Observer', () {
    test('подписчики получают события', () {
      final engine = RuleEngine();
      final log = <BudgetEvent>[];
      engine.subscribe(_CaptureChannel(log));
      final budget = Budget(id: 1, name: 'Тест', period: DateTime(2026, 12));
      final health = Category(id: 1, name: 'Здоровье', limit: 0, initialBalance: 0);
      final fun = Category(id: 2, name: 'Развлечения', limit: 5000, initialBalance: 5000);
      budget..addCategory(health)..addCategory(fun);
      engine.registerRule(Rule(
        id: 1, priority: 1,
        spec: LimitExceededSpec(),
        strategy: TakeFromSourceStrategy(sourceName: 'Развлечения'),
        description: 'тест',
      ));
      engine.process(Transaction(id: 1, amount: -3000, date: DateTime.now(), description: 'тест'), health, budget);
      expect(log.length, 1);
      expect(log.first.type, 'rule_triggered');
    });
  });

  group('Roles', () {
    test('owner имеет все права', () {
      final u = User(id: 1, login: 'd', email: 'd@x.com', passwordHash: 'h', roles: [Role.owner]);
      expect(u.hasPermission(Permission.manageRules), true);
      expect(u.hasPermission(Permission.viewBudget), true);
      expect(u.hasPermission(Permission.editLimits), true);
      expect(u.hasPermission(Permission.receiveAlerts), true);
    });

    test('member не может настраивать правила', () {
      final u = User(id: 1, login: 'm', email: 'm@x.com', passwordHash: 'h', roles: [Role.member]);
      expect(u.hasPermission(Permission.manageRules), false);
      expect(u.hasPermission(Permission.viewBudget), true);
    });

    test('authenticate проверяет хеш', () {
      final u = User(id: 1, login: 'd', email: 'd@x.com', passwordHash: User.hashPassword('secret'), roles: [Role.owner]);
      expect(u.authenticate(User.hashPassword('secret')), true);
      expect(u.authenticate(User.hashPassword('wrong')), false);
    });
  });

  group('Audit', () {
    test('AuditLog пишет события движка', () {
      final engine = RuleEngine();
      final audit = AuditLog();
      engine.subscribe(audit);
      final budget = Budget(id: 1, name: 'Тест', period: DateTime(2026, 12));
      final health = Category(id: 1, name: 'Здоровье', limit: 0, initialBalance: 0);
      final fun = Category(id: 2, name: 'Развлечения', limit: 5000, initialBalance: 5000);
      budget..addCategory(health)..addCategory(fun);
      engine.registerRule(Rule(
        id: 1, priority: 1,
        spec: LimitExceededSpec(),
        strategy: TakeFromSourceStrategy(sourceName: 'Развлечения'),
        description: 'тест',
      ));
      engine.process(Transaction(id: 1, amount: -3000, date: DateTime.now(), description: 'тест'), health, budget);
      expect(audit.entries.length, 1);
      expect(audit.entries.first.action, 'rule_triggered');
    });

    test('record пишет ручные изменения', () {
      final audit = AuditLog();
      final user = User(id: 1, login: 'd', email: 'd@x.com', passwordHash: 'h', roles: [Role.owner]);
      audit.record(user, 'edit_limit', '1000', '2000');
      expect(audit.entries.length, 1);
      expect(audit.entries.first.userLogin, 'd');
      expect(audit.entries.first.oldValue, '1000');
      expect(audit.entries.first.newValue, '2000');
    });
  });
}

/// Вспомогательная стратегия для теста приоритета
class _CaptureStrategy implements IReallocationStrategy {
  final String label;
  double? capturedAmount;
  _CaptureStrategy(this.label);
  @override
  ActionResult apply(Budget budget, Category target, double amount) {
    capturedAmount = amount;
    return ActionResult(
      status: ActionStatus.completed,
      requestedAmount: amount,
      transferredAmount: amount,
      remainingDeficit: 0,
    );
  }
}

/// Вспомогательный канал для теста Observer
class _CaptureChannel implements INotificationChannel {
  final List<BudgetEvent> log;
  _CaptureChannel(this.log);
  @override
  void send(BudgetEvent event) => log.add(event);
}