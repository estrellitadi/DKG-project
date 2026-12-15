import 'package:flutter/material.dart';
import 'package:dkg_projekt/dkg_projekt.dart';

class SourceSelectionDialog extends StatelessWidget {
  final double deficit;
  final Category targetCategory;
  final List<Category> availableSources;

  const SourceSelectionDialog({
    super.key,
    required this.deficit,
    required this.targetCategory,
    required this.availableSources,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Не хватает средств'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Категория «${targetCategory.name}» в дефиците на '
            '${deficit.toStringAsFixed(0)} ₽.',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text('Откуда взять недостающую сумму?'),
          const SizedBox(height: 12),
          ...availableSources.map((source) {
            final free = source.balance - source.limit * 0.2;
            final hasReserve = free > 0;
            return ListTile(
              leading: Icon(
                Icons.account_balance_wallet,
                color: hasReserve ? Colors.green : Colors.orange,
              ),
              title: Text(source.name),
              subtitle: Text(
                hasReserve
                    ? 'Свободно: ${free.toStringAsFixed(0)} ₽'
                    : 'Нет запаса — будет нарушен порог риска',
              ),
              onTap: () => Navigator.pop(context, source),
            );
          }),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Оставить в дефиците'),
        ),
      ],
    );
  }
}