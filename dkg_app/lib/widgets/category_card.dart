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

  // Сочные градиенты в стиле iOS-иконок
  List<Color> _gradient(Category c) {
    if (c.isFrozen) return [const Color(0xFF5AC8FA), const Color(0xFF0A84FF)];
    if (c.isExceeded) return [const Color(0xFFFF453A), const Color(0xFFC0392B)];
    if (c.balance < c.limit * 0.2) return [const Color(0xFFFF9F0A), const Color(0xFFFF6B00)];
    return [const Color(0xFF34C759), const Color(0xFF248A3D)];
  }

  Color _accent(Category c) => _gradient(c).first;

  String _translateState(String s) => switch (s) {
        'Normal' => 'Норма',
        'Risk' => 'Риск',
        'Exceeded' => 'Превышение',
        'Frozen' => 'Заморожена',
        _ => s,
      };

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    final colors = _gradient(c);
    final accent = colors.first;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final spent = (c.limit - c.balance).clamp(0.0, c.limit);
    final progress = c.limit > 0 ? spent / c.limit : 0.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [const Color(0xFF1C1C1E), const Color(0xFF1C1C1E)]
              : [Colors.white, colors[0].withOpacity(0.06)],
        ),
        border: Border.all(
          color: accent.withOpacity(dark ? 0.5 : 0.25),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(dark ? 0.35 : 0.25),
            blurRadius: 18,
            spreadRadius: -2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            Row(
              children: [
                // «Сквиркл»-иконка как на iPhone
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.45),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(_icon(c.name), color: Colors.white, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                              letterSpacing: -0.3,
                              color: dark ? Colors.white : const Color(0xFF1C1C1E))),
                      const SizedBox(height: 3),
                      Text(
                        _translateState(c.state.name),
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: accent),
                      ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Text(
                    '${c.balance.toStringAsFixed(0)} / ${c.limit.toStringAsFixed(0)} ₽',
                    key: ValueKey(c.balance),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _fav = !_fav),
                  icon: Icon(
                    _fav ? Icons.favorite : Icons.favorite_border,
                    color: _fav ? const Color(0xFFFF2D55) : Colors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: accent,
                backgroundColor: dark
                    ? Colors.white.withOpacity(0.08)
                    : Colors.black.withOpacity(0.06),
              ),
            ),
          ],
        ),
      ),
    );
  }
}