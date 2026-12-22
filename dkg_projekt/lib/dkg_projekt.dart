/// Публичный API пакета dkg_projekt.
///
/// Баррель-файл: единая точка входа, через которую внешние модули
/// (пример, тесты, клиентское приложение) получают доступ к классам
/// движка, не зная внутренней структуры папок src/ (п. 2 задания —
/// платформенная независимость и инкапсуляция реализации).
library;

// Домен
export 'src/domain/transaction.dart';
export 'src/domain/category.dart';
export 'src/domain/budget.dart';

// Движок правил
export 'src/engine/rule.dart';
export 'src/engine/rule_engine.dart';
export 'src/engine/specifications/specification.dart';
export 'src/engine/strategies/reallocation_strategy.dart';
export 'src/engine/action_result.dart';

// Оповещения
export 'src/notifications/notification.dart';

// Безопасность и аудит
export 'src/security/permission.dart';
export 'src/security/role.dart';
export 'src/security/user.dart';
export 'src/security/audit_log.dart';

// Репозитории
export 'src/repositories/repositories.dart';