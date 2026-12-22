import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Инициализация SQLite-базы данных приложения DKG.
///
/// Создаёт таблицы для хранения категорий, транзакций, правил,
/// событий движка и записей аудита. При повторном запуске
/// база открывается без пересоздания (данные сохраняются).
class AppDatabase {
  static Database? _database;

  /// Получить экземпляр базы данных (singleton).
  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    databaseFactory = databaseFactoryFfiWeb;
    return await openDatabase(
      'dkg_budget.db',
      version: 1,
      onCreate: _onCreate,
    );
  }

  /// Создание таблиц при первом запуске.
  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        limit REAL NOT NULL,
        balance REAL NOT NULL,
        freeze_on_exceeded INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY,
        category_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        description TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE rules (
        id INTEGER PRIMARY KEY,
        priority INTEGER NOT NULL,
        spec_type TEXT NOT NULL,
        strategy_type TEXT NOT NULL,
        source_name TEXT,
        description TEXT NOT NULL,
        enabled INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        category_name TEXT NOT NULL,
        balance_at_event REAL NOT NULL,
        amount REAL NOT NULL,
        timestamp TEXT NOT NULL,
        message TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE audit_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        action TEXT NOT NULL,
        user_login TEXT,
        old_value TEXT NOT NULL,
        new_value TEXT NOT NULL,
        date TEXT NOT NULL
      )
    ''');
  }

  /// Закрыть базу (для тестов).
  static Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}