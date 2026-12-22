# DKG — Движок правил бюджетирования

Объектно-ориентированный движок правил бюджетирования с автоматическим
перераспределением средств и оповещениями о превышении лимитов.

## Демо
https://estrellitadi.github.io/DKG-project/

> В web-версии данные сохраняются в localStorage браузера: добавь трату,
> перезагрузи страницу — баланс останется.

**Студент:** Сагадеева Д.А., группа ИТ-24107  
**Руководитель:** Тюжина И.В.  
**Дисциплина:** Объектно-ориентированное программирование  
**Дата:** Декабрь 2026

## Для кого и какую задачу решает
Приложение для людей, которые ведут личный бюджет, но устают вручную
«перекладывать» деньги между категориями при непредвиденных тратах.
DKG сам перераспределяет средства по настраиваемым правилам вида
«Если X, то Y» и уведомляет пользователя — снижает когнитивную нагрузку.

## Что реализовано

- **5 паттернов проектирования:** Strategy, Chain of Responsibility, Specification (Фаулер), Observer, State
- **ActionResult** — разделение «условие выполнено» и «действие выполнено»
- **AndSpec + CategoryIdSpec** — композиция условий и привязка правил к категориям
- **SQLite-хранение** через интерфейсы репозиториев (desktop/mobile)
- **localStorage** через shared_preferences (web)
- **Ролевая модель** User–Role–Permission
- **Журнал аудита** через AuditLog
- **17 юнит-тестов** — все проходят
- **iOS-стиль UI** с градиентами, тёмная тема, русские названия состояний

## Архитектура

dkg_projekt/ ← чистый Dart-пакет (ядро, без UI)
lib/src/
domain/ ← Category, Budget, Transaction
engine/ ← RuleEngine, Rule
specifications/ ← ISpecification, AndSpec, CategoryIdSpec
strategies/ ← IReallocationStrategy, 4 стратегии
notifications/ ← IEventPublisher, INotificationChannel
security/ ← User, Role, Permission, AuditLog
repositories/ ← интерфейсы хранения
dkg_app/ ← Flutter UI + реализации хранения
lib/
data/ ← SQLite-репозитории, WebStorage
widgets/ ← CategoryCard, SpendingChart, ActivityFeed
dialogs/ ← SourceSelectionDialog

## Запуск

### Web (демо)
```bash
cd dkg_app
flutter pub get
flutter run -d chrome --web-port=8080
```

### Desktop (SQLite)
```bash
cd dkg_app
flutter run -d windows
```

### Тесты
```bash
cd dkg_projekt
dart test
```


### 5. Скриншоты
```markdown
## Скриншоты

| Светлая тема | Тёмная тема |
|---|---|
| Начальный экран с состояниями Норма/Риск | Заморозка категории + диалог дефицита |

![alt text](<Group 1 (13).png>)
![alt text](<Group 4 (1).png>)

## Паттерны

| Паттерн | Классы |
|---|---|
| Strategy | `IReallocationStrategy`, `TakeFromSourceStrategy`, `SmartTakeStrategy`, `FreezeCategoryStrategy`, `NotifyOnlyStrategy` |
| Chain of Responsibility | `RuleEngine`, `Rule` (сортировка по приоритету) |
| Specification | `ISpecification`, `LimitExceededSpec`, `LowBalanceSpec`, `RiskSpec`, `CategoryIdSpec`, `AndSpec` |
| Observer | `IEventPublisher`, `INotificationChannel`, `EmailNotifier`, `TelegramNotifier`, `WebhookNotifier`, `AuditLog` |
| State | `CategoryState`, `NormalState`, `RiskState`, `ExceededState`, `FrozenState` |

## Документация

Полное описание в файле курсовой работы (Word).

## Результаты тестирования

Скриншот тестов: `tests_passed.png`
