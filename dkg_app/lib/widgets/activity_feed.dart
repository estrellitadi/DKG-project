import 'package:flutter/material.dart';
import 'package:dkg_projekt/dkg_projekt.dart';

class ActivityFeed extends StatelessWidget {
  final List<BudgetEvent> events;
  const ActivityFeed({super.key, required this.events});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final recent = events.reversed.take(5).toList();
    if (recent.isEmpty) {
      return Text('Событий пока нет — добавьте трату',
          style: TextStyle(color: Colors.grey));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: recent.map((e) {
        final time = '${e.timestamp.hour.toString().padLeft(2, '0')}:'
            '${e.timestamp.minute.toString().padLeft(2, '0')}';
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.bolt, color: Colors.indigo, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  e.message,
                  style: TextStyle(
                      fontSize: 13,
                      color: dark ? Colors.white70 : Colors.black87),
                ),
              ),
              Text(time,
                  style: TextStyle(
                      fontSize: 11,
                      color: dark ? Colors.white54 : Colors.grey)),
            ],
          ),
        );
      }).toList(),
    );
  }
}