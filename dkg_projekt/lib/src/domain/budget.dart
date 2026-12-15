import 'category.dart';

/// Агрегат паттернов: корневой объект бюджета.
///
/// Хранит набор категорий и предоставляет движку правил
/// доступ к ним для поиска категории-источника при
/// перераспределении (п. 3, 5 задания).
class Budget {
  final int id;
  final String name;
  final DateTime period;
  final List<Category> _categories = [];

  Budget({
    required this.id,
    required this.name,
    required this.period,
  });

  List<Category> get categories => List.unmodifiable(_categories);

  /// Добавляет категорию в бюджет.
  void addCategory(Category c) => _categories.add(c);

  /// Поиск категории по идентификатору (используется движком).
  Category? findById(int id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Поиск категории по имени (используется стратегией
  /// TakeFromSourceStrategy для выбора источника средств).
  Category? findByName(String name) {
    for (final c in _categories) {
      if (c.name == name) return c;
    }
    return null;
  }

  /// Суммарный остаток по всем категориям (для дашборда, п. 4 задания).
  double get totalBalance =>
      _categories.fold(0.0, (sum, c) => sum + c.balance);

  /// Суммарный лимит по всем категориям.
  double get totalLimit =>
      _categories.fold(0.0, (sum, c) => sum + c.limit);

  @override
  String toString() =>
      'Budget($name, period: $period, '
      'categories: ${_categories.length}, '
      'totalBalance: $totalBalance)';
}