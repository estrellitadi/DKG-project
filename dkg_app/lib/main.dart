import 'package:flutter/material.dart';
import 'package:dkg_projekt/dkg_projekt.dart';
import 'widgets/category_card.dart';
import 'widgets/activity_feed.dart';
import 'widgets/spending_chart.dart';
import 'widgets/money_transfer_animation.dart';
import 'dialogs/source_selection_dialog.dart';
import 'data/sqlite_repositories.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'data/web_storage.dart';

void main() => runApp(const DkgApp());

class DkgApp extends StatefulWidget {
  const DkgApp({super.key});
  @override
  State<DkgApp> createState() => _DkgAppState();
}

class _DkgAppState extends State<DkgApp> {
  ThemeMode _mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DKG',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF0A84FF),      // iOS синий
          secondary: Color(0xFF5E5CE6),    // iOS индиго
          surface: Color(0xFF1C1C1E),      // iOS карточки
          background: Color(0xFF000000),   // Глубокий чёрный
          error: Color(0xFFFF453A),        // iOS красный
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: Colors.white,
          onBackground: Colors.white,
          onError: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(0xFF000000),
        cardColor: const Color(0xFF1C1C1E),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1C1C1E),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      themeMode: _mode,
      home: DashboardScreen(
        onToggleTheme: () => setState(() {
          _mode = _mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
        }),
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const DashboardScreen({super.key, required this.onToggleTheme});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final Map<int, GlobalKey> _cardKeys = {};
  late Budget budget;
  late RuleEngine engine;
  late SqliteCategoryRepository _categoryRepo;
  late SqliteRuleRepository _ruleRepo;
  late SqliteEventRepository _eventRepo;
  late SqliteAuditRepository _auditRepo;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initApp();
  }

    Future<void> _initApp() async {
    engine = RuleEngine();
    engine.subscribe(AuditLog());

    if (kIsWeb) {
      budget = Budget(id: 1, name: 'Мой бюджет', period: DateTime(2026, 12));
      final saved = await WebStorage.load();
      if (saved.isEmpty) {
        budget
          ..addCategory(Category(id: 1, name: 'Развлечения', limit: 5000, initialBalance: 2000))
          ..addCategory(Category(id: 2, name: 'Продукты', limit: 10000, initialBalance: 1500))
          ..addCategory(Category(id: 3, name: 'Транспорт', limit: 1000, initialBalance: 1000));
        await WebStorage.save(budget.categories);
      } else {
        for (final c in saved) budget.addCategory(c);
      }
      _registerDefaultRules();
      setState(() => _isLoading = false);
      return;
    }

    // Не-web: SQLite
    _categoryRepo = SqliteCategoryRepository();
    _ruleRepo = SqliteRuleRepository();
    _eventRepo = SqliteEventRepository();
    _auditRepo = SqliteAuditRepository();

    final savedCategories = await _categoryRepo.loadAll();
    final savedRules = await _ruleRepo.loadAll();

    if (savedCategories.isEmpty) {
      budget = Budget(id: 1, name: 'Мой бюджет', period: DateTime(2026, 12));
      final food = Category(id: 1, name: 'Продукты', limit: 10000, initialBalance: 10000);
      final fun = Category(id: 2, name: 'Развлечения', limit: 5000, initialBalance: 5000);
      final transport = Category(id: 3, name: 'Транспорт', limit: 1000, initialBalance: 1000);
      budget..addCategory(food)..addCategory(fun)..addCategory(transport);
      await _categoryRepo.save(food);
      await _categoryRepo.save(fun);
      await _categoryRepo.save(transport);
    } else {
      budget = Budget(id: 1, name: 'Мой бюджет', period: DateTime(2026, 12));
      for (final c in savedCategories) budget.addCategory(c);
    }

    if (savedRules.isEmpty) {
      _registerDefaultRules();
      for (final rule in engine.rules) await _ruleRepo.save(rule);
    } else {
      for (final rule in savedRules) engine.registerRule(rule);
    }

    engine.subscribe(_DbEventSaver(_eventRepo));
    setState(() => _isLoading = false);
  }

  void _registerDefaultRules() {
    engine
      ..registerRule(Rule(id: 1, priority: 1,
          spec: AndSpec(CategoryIdSpec(3), LimitExceededSpec()),
          strategy: FreezeCategoryStrategy(),
          description: 'Заморозить Транспорт при превышении'))
      ..registerRule(Rule(id: 2, priority: 2,
          spec: LowBalanceSpec(),
          strategy: NotifyOnlyStrategy(),
          description: 'Предупреждение о зоне риска'))
      ..registerRule(Rule(id: 3, priority: 3,
          spec: LimitExceededSpec(),
          strategy: TakeFromSourceStrategy(sourceName: 'Развлечения'),
          description: 'Взять из Развлечений при превышении'))
      ..registerRule(Rule(id: 4, priority: 4,
          spec: LimitExceededSpec(),
          strategy: SmartTakeStrategy(),
          description: 'Покрыть дефицит из свободных категорий'));
  }

  double get _totalBalance => budget.categories.fold(0.0, (s, c) => s + c.balance);
  double get _totalLimit => budget.categories.fold(0.0, (s, c) => s + c.limit);

  void _playTransfer(int fromId, int toId, double amount) {
    final f = _cardKeys[fromId];
    final t = _cardKeys[toId];
    if (f == null || t == null) return;
    MoneyTransferAnimation.play(
        context: context, fromKey: f, toKey: t, amount: amount);
  }

  Map<int, double> _snapshot() =>
      {for (final c in budget.categories) c.id: c.balance};

  void _animateAutoTransfer(Map<int, double> before, Category target) {
    Category? donor;
    double maxDrop = 0;
    for (final c in budget.categories) {
      if (c.id == target.id) continue;
      final drop = (before[c.id] ?? 0) - c.balance;
      if (drop > maxDrop) {
        maxDrop = drop;
        donor = c;
      }
    }
    if (donor != null && maxDrop > 0) {
      _playTransfer(donor.id, target.id, maxDrop);
    }
  }

  Future<void> _handleDeficit(Category category) async {
    if (category.balance >= 0) return;
    final deficit = category.balance.abs();
    final sources = budget.categories
    .where((c) => c.id != category.id && c.balance > 0 && !c.isFrozen)
    .toList();
    if (sources.isEmpty) {
      _snack('⚠️ Бюджет в дефиците: не хватает ${deficit.toStringAsFixed(0)} ₽ на «${category.name}». Свободных средств нет.', Colors.red);
      return;
    }
    final sel = await showDialog<Category>(
      context: context,
      builder: (context) => SourceSelectionDialog(
        deficit: deficit, targetCategory: category, availableSources: sources),
    );
    if (sel != null) {
      final take = deficit <= sel.balance ? deficit : sel.balance;
      if (take <= 0) {
        _snack('Нет доступных источников для покрытия дефицита.', Colors.red);
      return;
      }
      sel.withdraw(take);
      category.deposit(take);
      setState(() {});
      _playTransfer(sel.id, category.id, take);
      final rem = deficit - take;
      if (rem > 0) {
        _snack('Взято ${take.toStringAsFixed(0)} ₽ из «${sel.name}». Всё равно не хватает ${rem.toStringAsFixed(0)} ₽.', Colors.orange);
      } else if (sel.balance < sel.limit * 0.2) {
        _snack('Дефицит покрыт из «${sel.name}», но категория ниже порога риска.', Colors.deepOrange);
      } else {
        _snack('Дефицит покрыт из «${sel.name}».', Colors.green);
      }
    }
  }

  void _snack(String m, Color c) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(m), backgroundColor: c));

  Future<void> _showAddSheet() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (modalContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(modalContext).viewInsets.bottom,
          left: 16, right: 16, top: 16),
          child: _AddForm(categories: budget.categories, onSubmit: (amount, category) async {
          final tx = Transaction(
            id: DateTime.now().millisecondsSinceEpoch,
            amount: -amount, date: DateTime.now(), description: 'Трата');
          final before = _snapshot();
          try {
            final ok = engine.process(tx, category, budget);
            if (kIsWeb) await WebStorage.save(budget.categories);
            else await _categoryRepo.save(category);
            setState(() {});
            _snack(ok ? engine.eventLog.last.message : 'Транзакция добавлена, правил не сработало',
                ok ? Colors.indigo : Colors.green);
            if (ok) _animateAutoTransfer(before, category);
          } on StateError catch (e) {
            _snack(e.message, Colors.red);
          }
          Navigator.pop(modalContext);  // ← сначала закрываем форму
          // Потом, если есть дефицит, открываем диалог выбора донора
          if (category.balance < 0) {
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted) _handleDeficit(category);
            });
          }
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = dark ? const Color(0xFF252830) : Colors.white;
    final titleColor = dark ? Colors.white : Colors.black;
    final subColor = dark ? Colors.white70 : Colors.black87;

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF1A1D24) : const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'DKG - Мой бюджет',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.5,
          ),
        ),
        backgroundColor: dark 
            ? const Color(0xFF000000) 
            : const Color(0xFF5856D6),  // iOS индиго
        foregroundColor: Colors.white,
        elevation: dark ? 0 : 8,
        shadowColor: dark ? Colors.transparent : const Color(0xFF5856D6).withOpacity(0.3),
        actions: [
          IconButton(
            onPressed: widget.onToggleTheme,
            icon: Icon(dark ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [Color(0xFF3F51B5), Color(0xFF7E57C2)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
              boxShadow: [BoxShadow(color: Colors.indigo.withOpacity(0.45), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Общий остаток', style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                Text('${_totalBalance.toStringAsFixed(0)} ₽',
                    style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('из ${_totalLimit.toStringAsFixed(0)} ₽ лимита',
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _totalLimit > 0 ? (_totalLimit - _totalBalance) / _totalLimit : 0,
                    color: Colors.white, backgroundColor: Colors.white24, minHeight: 8),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Категории', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: titleColor)),
          const SizedBox(height: 10),
          ...budget.categories.map((c) {
            final key = _cardKeys[c.id] ?? GlobalKey();
            return KeyedSubtree(key: key, child: CategoryCard(category: c));
          }),
          const SizedBox(height: 20),
          Text('Расходы по категориям', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: titleColor)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: dark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: SpendingChart(categories: budget.categories),
          ),
          const SizedBox(height: 20),
          Text('Лента движка', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: titleColor)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: dark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06)),
            ),
            child: ActivityFeed(events: engine.eventLog),
          ),
          const SizedBox(height: 12),
          Text('DKG · движок правил на Dart + Flutter UI',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: subColor.withOpacity(0.5))),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        icon: const Icon(Icons.add),
        label: const Text('Трата'),
        backgroundColor: dark ? const Color(0xFF3F51B5) : Colors.indigo,
        foregroundColor: Colors.white),
    );
  }
}

class _AddForm extends StatefulWidget {
  final List<Category> categories;
  final void Function(double amount, Category category) onSubmit;
  const _AddForm({required this.categories, required this.onSubmit});
  @override
  State<_AddForm> createState() => _AddFormState();
}

class _AddFormState extends State<_AddForm> {
  final _ctrl = TextEditingController();
  Category? _cat;
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Новая транзакция', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        DropdownButtonFormField<Category>(
          items: widget.categories.map((c) => DropdownMenuItem(value: c, child: Text(c.name))).toList(),
          onChanged: (v) => setState(() => _cat = v),
          decoration: const InputDecoration(labelText: 'Категория', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(controller: _ctrl, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Сумма, ₽', border: OutlineInputBorder())),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () {
            final a = double.tryParse(_ctrl.text) ?? 0;
            if (a > 0 && _cat != null) widget.onSubmit(a, _cat!);
          },
          child: const Text('Добавить трату')),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Подписчик на события движка, который сохраняет их в БД.
class _DbEventSaver implements INotificationChannel {
  final SqliteEventRepository _repo;
  _DbEventSaver(this._repo);

  @override
  void send(BudgetEvent event) async {
    await _repo.save(event);
  }
}

class _DbAuditSaver implements INotificationChannel {
  final SqliteAuditRepository _repo;
  _DbAuditSaver(this._repo);
  @override
  void send(BudgetEvent event) async {
    // AuditLog уже пишет в память, здесь можно дублировать в БД
    // Пока оставим пустым — AuditLog сам хранит записи
  }
}