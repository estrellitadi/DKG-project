import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dkg_projekt/dkg_projekt.dart';

/// Хранение категорий в localStorage браузера (web-сборка).
/// Закрывает п.8 задания (сохранение/восстановление) на web
/// без настройки SQLite WASM-worker.
class WebStorage {
  static const _key = 'dkg_categories_v1';

  static Future<List<Category>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list.map((e) {
      final m = e as Map<String, dynamic>;
      return Category(
        id: m['id'] as int,
        name: m['name'] as String,
        limit: (m['limit'] as num).toDouble(),
        initialBalance: (m['balance'] as num).toDouble(),
        freezeOnExceeded: m['freeze'] as bool? ?? false,
      );
    }).toList();
  }

  static Future<void> save(List<Category> categories) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(categories.map((c) => {
      'id': c.id, 'name': c.name, 'limit': c.limit,
      'balance': c.balance, 'freeze': c.freezeOnExceeded,
    }).toList());
    await prefs.setString(_key, raw);
  }
}