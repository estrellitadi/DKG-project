import 'package:flutter/material.dart';
import 'package:dkg_projekt/dkg_projekt.dart';

class CategoryCard extends StatefulWidget {
  final Category category;
  const CategoryCard({super.key, required this.category});

  @override
  State<CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<CategoryCard> {
  bool _fav = false;

  IconData _icon(String n) => switch (n) {
    'Развлечения' => Icons.sports_esports,
    'Продукты' => Icons.local_grocery_store,
    'Транспорт' => Icons.directions_car,
    'Здоровье' => Icons.favorite,
    _ => Icons.category,
  };

  Color _stateColor(Category c) {
    if (c.isFrozen) return Colors.blueGrey;
    if (c.isExceeded) return Colors.red.shade400;
    if (c.balance < c.limit * 0.2) return Colors.orange.shade400;
    return Colors.green.shade400;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    final color = _stateColor(c);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final spent = (c.limit - c.balance).clamp(0.0, c.limit);
    final progress = c.limit > 0 ? spent / c.limit : 0.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: dark ? Colors.grey.shade800 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: color, width: 5)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                // круглая иконка-аватар в стиле 1Money
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [color, color.withOpacity(0.6)],
                    ),
                  ),
                  child: Icon(_icon(c.name), color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name,
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: dark ? Colors.white : Colors.black)),
                      const SizedBox(height: 2),
                      Text(c.state.name,
                          style: TextStyle(
                              fontSize: 12, color: color.withOpacity(0.9))),
                    ],
                  ),
                ),
                // анимация смены суммы
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Text(
                    '${c.balance.toStringAsFixed(0)} / ${c.limit.toStringAsFixed(0)} ₽',
                    key: ValueKey(c.balance),
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: dark ? Colors.white : Colors.black87),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() => _fav = !_fav);
                    print('Вы добавили в избранное');
                  },
                  icon: Icon(Icons.favorite,
                      color: _fav ? Colors.red : Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                color: color,
                backgroundColor: dark ? Colors.grey.shade700 : Colors.grey.shade200,
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}