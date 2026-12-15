import 'package:flutter/material.dart';
import 'package:dkg_projekt/dkg_projekt.dart';
import 'widgets/category_card.dart';
import 'widgets/activity_feed.dart';
import 'widgets/spending_chart.dart';
import 'widgets/money_transfer_animation.dart';
import 'dialogs/source_selection_dialog.dart';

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
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF1A1D24),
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
  late final Budget budget;
  late final RuleEngine engine;
  final Map<int, GlobalKey> _cardKeys = {};

  @override
  void initState() {
    super.initState();
    budget = Budget(id: 1, name: 'Мой бюджет', period: DateTime(2026, 12));
    engine = RuleEngine();
    budget
      ..addCategory(Category(id: 1, name: 'Развлечения', limit: 5000, initialBalance: 2000))
      ..addCategory(Category(id: 2, name: 'Продукты', limit: 10000, initialBalance: 1500))
      ..addCategory(Category(id: 3, name: 'Транспорт', limit: 1000, initialBalance: 1000));
    engine
      ..registerRule(Rule(
        id: 1, priority: 1,
        spec: LimitExceededSpec(),
        strategy: SmartTakeStrategy(),
        description: 'Покрыть дефицит из свободных категорий'))
      ..subscribe(EmailNotifier(recipientEmail: 'diana@example.com'))
      ..subscribe(TelegramNotifier(chatId: '@diana'))
      ..subscribe(AuditLog());
    for (final c in budget.categories) _cardKeys[c.id] = GlobalKey();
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
    final sources = budget.categories.where((c) => c.id != category.id).toList();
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

  void _showAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (modalContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(modalContext).viewInsets.bottom,
          left: 16, right: 16, top: 16),
        child: _AddForm(categories: budget.categories, onSubmit: (amount, category) {
          final tx = Transaction(
            id: DateTime.now().millisecondsSinceEpoch,
            amount: -amount, date: DateTime.now(), description: 'Трата');
          final before = _snapshot();
          try {
            final ok = engine.process(tx, category, budget);
            setState(() {});
            _snack(ok ? engine.eventLog.last.message : 'Транзакция добавлена, правил не сработало',
                ok ? Colors.indigo : Colors.green);
            if (ok) _animateAutoTransfer(before, category);
            _handleDeficit(category);
          } on StateError catch (e) {
            _snack(e.message, Colors.red);
          }
          Navigator.pop(modalContext);
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = dark ? const Color(0xFF252830) : Colors.white;
    final titleColor = dark ? Colors.white : Colors.black;
    final subColor = dark ? Colors.white70 : Colors.black87;

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF1A1D24) : const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Мой бюджет'),
        backgroundColor: dark ? const Color(0xFF252830) : Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 0,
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