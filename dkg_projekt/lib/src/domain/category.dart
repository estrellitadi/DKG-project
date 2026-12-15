import 'transaction.dart';

/// Контекст паттерна State.
///
/// [Category] инкапсулирует «виртуальный конверт» бюджета: лимит, текущий
/// остаток и список транзакций. Поведение категории при изменении баланса
/// делегируется объекту [_state] — это и есть реализация паттерна
/// «Состояние» (см. Рис. 2.3 и п. 2, 5 задания на курсовую).
class Category {
  final int id;
  final String name;

  /// Максимальная сумма расходов по категории за период (см. глоссарий).
  double limit;

  /// Текущий остаток. Положительный — есть свободные средства,
  /// отрицательный — лимит превышен.
  double _balance;

  /// Флаг, который выставляет движок правил ([RuleEngine]) при срабатывании
  /// стратегии заморозки. Связывает State с паттернами Strategy /
  /// Chain of Responsibility (п. 5 задания).
  bool freezeOnExceeded;

  /// Текущее состояние категории. Ссылка на объект-состояние.
  CategoryState _state;

  /// История транзакций категории (п. 4 задания — хранение истории операций).
  final List<Transaction> _transactions = [];

  Category({
    required this.id,
    required this.name,
    required this.limit,
    double initialBalance = 0,
    this.freezeOnExceeded = false,
  })  : _balance = initialBalance,
        _state = NormalState() {
    _recalculateState();
  }

  double get balance => _balance;
  // Инкапсуляция состояния (паттерн State)
  // ignore: unnecessary_getters_setters
  CategoryState get state => _state;
  // ignore: unnecessary_getters_setters
  set state(CategoryState newState) => _state = newState;
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  /// Порог зоны риска: 20% лимита (см. Рис. 2.3, условие [баланс < 20% лимита]).
  double get _riskThreshold => limit * 0.2;

  /// Основной сценарий (п. 1.3.2, шаг 1–3): добавить транзакцию и пересчитать
  /// остаток. Замороженная категория отклоняет новые траты (Рис. 2.3, Frozen).
  ///
  /// throws [StateError] — если категория заморожена.
  void addTransaction(Transaction t) {
    if (_state is FrozenState) {
      throw StateError(
        'Категория «$name» заморожена: новые транзакции отклоняются',
      );
    }
    _transactions.add(t);
    _balance += t.amount; // amount < 0 для расходов, > 0 для доходов
    _recalculateState();
  }

  /// Пополнение (используется стратегией перераспределения TakeFromSource).
  void deposit(double amount) {
    _balance += amount;
    _recalculateState();
  }

  /// Списание (используется стратегией перераспределения TakeFromSource).
  void withdraw(double amount) {
    _balance -= amount;
    _recalculateState();
  }

  /// Ручное снятие заморозки (переход Frozen → Normal по onNormal, Рис. 2.3).
  void unfreeze() {
    freezeOnExceeded = false;
    _state.onNormal(this); // FrozenState.onNormal → c.state = NormalState()
  }

  bool get isExceeded => _balance < 0;
  bool get isFrozen => _state is FrozenState;

  /// Триггер выбора нужного события по новому балансу.
  /// Вызывает onLimitExceeded / onRisk / onNormal — те самые методы-переходы
  /// с диаграммы состояний.
  void _recalculateState() {
    if (_state is FrozenState) return;
    final previousState = _state;
    if (_balance < 0) {
      _state.onLimitExceeded(this);
    } else if (_balance < _riskThreshold) {
      _state.onRisk(this);
    } else {
      _state.onNormal(this);
    }
    // Если состояние изменилось, вызываем обработчик на новом состоянии
    if (previousState != _state && !(_state is FrozenState)) {
      if (_balance < 0) {
        _state.onLimitExceeded(this);
      } else if (_balance < _riskThreshold) {
        _state.onRisk(this);
      } else {
        _state.onNormal(this);
      }
    }
}

  @override
  String toString() =>
      'Category($name: $_balance / $limit, state: ${_state.name})';
}

/// Абстракция состояния (паттерн State).
///
/// Каждое конкретное состояние знает, в какое состояние перевести контекст
/// при том или ином событии. Добавление нового состояния не требует правки
/// [Category] — принцип открытости/закрытости (п. 2 задания).
abstract class CategoryState {
  String get name;

  /// Событие: баланс опустился ниже порога риска.
  void onRisk(Category c);

  /// Событие: баланс ушёл в минус (лимит превышен).
  void onLimitExceeded(Category c);

  /// Событие: баланс вернулся в норму.
  void onNormal(Category c);
}

/// Категория в норме: баланс ≥ 20% лимита.
/// Поведение: транзакции принимаются, уведомлений нет (Рис. 2.3).
class NormalState implements CategoryState {
  @override
  String get name => 'Normal';

  @override
  void onRisk(Category c) => c.state = RiskState();

  @override
  void onLimitExceeded(Category c) => c.state = ExceededState();

  @override
  void onNormal(Category c) {} // остаёмся в Normal
}

/// Категория в зоне риска: 0 ≤ баланс < 20% лимита.
/// Поведение: транзакции принимаются, отправляется предупреждение (Рис. 2.3).
class RiskState implements CategoryState {
  @override
  String get name => 'Risk';

  @override
  void onRisk(Category c) {} // остаёмся в Risk

  @override
  void onLimitExceeded(Category c) => c.state = ExceededState();

  @override
  void onNormal(Category c) => c.state = NormalState();
}

/// Лимит превышен: баланс < 0, требуется перераспределение (Рис. 2.3).
/// Поведение: движок ищет правило, отправляется алерт.
class ExceededState implements CategoryState {
  @override
  String get name => 'Exceeded';

  @override
  void onRisk(Category c) {} // остаёмся в Exceeded

  @override
  void onLimitExceeded(Category c) {
    // Переход Exceeded → Frozen по правилу заморозки (п. 6 функциональных
    // требований: тип правила «заморозка категории»).
    if (c.freezeOnExceeded) c.state = FrozenState();
  }

  @override
  void onNormal(Category c) => c.state = NormalState();
}

/// Категория заморожена: новые транзакции блокируются (Рис. 2.3).
class FrozenState implements CategoryState {
  @override
  String get name => 'Frozen';

  @override
  void onRisk(Category c) {} // заморожена — реакция подавлена

  @override
  void onLimitExceeded(Category c) {} // остаёмся Frozen

  @override
  void onNormal(Category c) => c.state = NormalState();
}