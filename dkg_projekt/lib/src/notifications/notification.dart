import '../engine/rule_engine.dart';

/// Канал оповещений через email (паттерн Observer).
class EmailNotifier implements INotificationChannel {
  final String recipientEmail;

  EmailNotifier({required this.recipientEmail});

  @override
  void send(BudgetEvent event) {
    print('[EmailNotifier] Отправка на $recipientEmail: '
        '${event.message}');
  }
}

/// Канал оповещений через Telegram (паттерн Observer).
class TelegramNotifier implements INotificationChannel {
  final String chatId;

  TelegramNotifier({required this.chatId});

  @override
  void send(BudgetEvent event) {
    print('[TelegramNotifier] Отправка в чат $chatId: '
        '${event.message}');
  }
}

/// Канал оповещений через webhook (паттерн Observer).
class WebhookNotifier implements INotificationChannel {
  final String url;

  WebhookNotifier({required this.url});

  @override
  void send(BudgetEvent event) {
    print('[WebhookNotifier] Отправка на $url: ${event.message}');
  }
}