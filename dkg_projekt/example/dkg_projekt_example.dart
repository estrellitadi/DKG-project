import 'package:dkg_projekt/dkg_projekt.dart';

// === Демонстрация расширяемости паттерна Specification (п. 3 задания) ===
// Новые условия добавляются НОВЫМИ классами без изменения движка.
// Это и есть принцип открытости/закрытости (OCP).

/// Условие: лимит превышен ИМЕННО в категории «Здоровье».
class HealthLimitExceededSpec implements ISpecification {
  @override
  bool isSatisfiedBy(Category c) => c.name == 'Здоровье' && c.isExceeded;
}

/// Условие: лимит превышен ИМЕННО в категории «Транспорт».
class TransportLimitExceededSpec implements ISpecification {
  @override
  bool isSatisfiedBy(Category c) => c.name == 'Транспорт' && c.isExceeded;
}

void main() {
  print('=== DKG: демонстрация работы движка правил ===\n');

  // 1. Создаём бюджет и категории (п. 1.3.3 ФТ-1: лимиты по категориям).
  final budget = Budget(
    id: 1,
    name: 'Семейный бюджет',
    period: DateTime(2026, 12),
  );
  final health = Category(id: 1, name: 'Здоровье', limit: 0, initialBalance: 0);
  final fun = Category(id: 2, name: 'Развлечения', limit: 5000, initialBalance: 5000);
  final transport = Category(id: 3, name: 'Транспорт', limit: 1000, initialBalance: 1000);
  final food = Category(id: 4, name: 'Продукты', limit: 10000, initialBalance: 10000);
  budget
    ..addCategory(health)
    ..addCategory(fun)
    ..addCategory(transport)
    ..addCategory(food);

  // 2. Создаём движок и подписываем каналы оповещений + аудит (п. 6 задания).
  final engine = RuleEngine();
  final audit = AuditLog();
  engine
    ..subscribe(EmailNotifier(recipientEmail: 'diana@example.com'))
    ..subscribe(TelegramNotifier(chatId: '@diana'))
    ..subscribe(audit); // аудит тоже Observer — пишет в журнал на каждое событие

  // 3. Регистрируем ТРИ типа правил (п. 1.3.3 ФТ-6): перераспределение,
  //    заморозка, уведомление без действия. Приоритет = порядок обработки.
  engine
    ..registerRule(Rule(
      id: 1,
      priority: 1,
      spec: HealthLimitExceededSpec(),
      strategy: TakeFromSourceStrategy(sourceName: 'Развлечения'),
      description: 'Покрыть "Здоровье" из "Развлечений"',
    ))
    ..registerRule(Rule(
      id: 2,
      priority: 2,
      spec: TransportLimitExceededSpec(),
      strategy: FreezeCategoryStrategy(),
      description: 'Заморозить "Транспорт" при превышении',
    ))
    ..registerRule(Rule(
      id: 3,
      priority: 3,
      spec: LowBalanceSpec(),
      strategy: NotifyOnlyStrategy(),
      description: 'Предупредить о риске по "Продуктам"',
    ));

  // 4. Демонстрация ролевого доступа (п. 7 задания).
  final owner = User(
    id: 1,
    login: 'diana',
    email: 'diana@example.com',
    passwordHash: User.hashPassword('secret'),
    roles: [Role.owner],
  );
  final member = User(
    id: 2,
    login: 'husband',
    email: 'husband@example.com',
    passwordHash: User.hashPassword('pass'),
    roles: [Role.member],
  );
  print('[Доступ] владелец может настраивать правила: '
      '${owner.hasPermission(Permission.manageRules)}');
  print('[Доступ] член семьи может настраивать правила: '
      '${member.hasPermission(Permission.manageRules)}');
  print('[Доступ] член семьи может просматривать бюджет: '
      '${member.hasPermission(Permission.viewBudget)}\n');

  // 5. ОСНОВНОЙ СЦЕНАРИЙ (п. 1.3.2): покупка лекарств 3000₽ при лимите "Здоровье"=0.
  print('--- Сценарий 1: непредвиденная трата на лекарства (3000 ₽) ---');
  final medTx = Transaction(
    id: 101,
    amount: -3000,
    date: DateTime(2026, 12, 15),
    description: 'Лекарства',
  );
  final triggered1 = engine.process(medTx, health, budget);
  print('Правило сработало: $triggered1');
  print('Здоровье:   ${health.balance} (состояние: ${health.state.name})');
  print('Развлечения: ${fun.balance} (состояние: ${fun.state.name})\n');

  // 6. СЦЕНАРИЙ ЗАМОРОЗКИ: трата 2000₽ на "Транспорт" при лимите 1000.
  print('--- Сценарий 2: превышение лимита "Транспорт" → заморозка ---');
  final transportTx = Transaction(
    id: 102,
    amount: -2000,
    date: DateTime(2026, 12, 15),
    description: 'Такси',
  );
  engine.process(transportTx, transport, budget);
  print('Транспорт заморожен: ${transport.isFrozen} '
      '(состояние: ${transport.state.name})');

  // 7. ОБРАБОТКА ОШИБКИ: попытка потратить в замороженной категории (п. 8 задания).
  print('\n--- Сценарий 3: попытка траты в замороженной категории ---');
  try {
    engine.process(
      Transaction(
        id: 103,
        amount: -500,
        date: DateTime(2026, 12, 15),
        description: 'Метро',
      ),
      transport,
      budget,
    );
  } on StateError catch (e) {
    print('Отклонено движком: ${e.message}');
  }

  // 8. СЦЕНАРИЙ РИСКА: крупная трата на "Продукты" → предупреждение без действия.
  print('\n--- Сценарий 4: риск по "Продуктам" → уведомление без действия ---');
  engine.process(
    Transaction(
      id: 104,
      amount: -8500,
      date: DateTime(2026, 12, 15),
      description: 'Закупка на неделю',
    ),
    food,
    budget,
  );
  print('Продукты: ${food.balance} (состояние: ${food.state.name})\n');

  // 9. ИТОГИ: журнал аудита (п. 6 задания).
  print('--- Журнал событий (аудит) ---');
  for (final e in audit.entries) {
    print(e);
  }

  print('\n--- Итоговый бюджет ---');
  print('Суммарный остаток: ${budget.totalBalance} ₽');
  print('Суммарный лимит:   ${budget.totalLimit} ₽');
  print('Всего событий в логе движка: ${engine.eventLog.length}');
}