import 'package:flutter/material.dart';
import 'package:dkg_projekt/dkg_projekt.dart';

class SpendingChart extends StatefulWidget {
  final List<Category> categories;
  const SpendingChart({super.key, required this.categories});

  @override
  State<SpendingChart> createState() => _SpendingChartState();
}

class _SpendingChartState extends State<SpendingChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
  }

  @override
  void didUpdateWidget(SpendingChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Сочные iOS-градиенты для столбцов
  List<Color> _gradientFor(Category c) {
    if (c.isFrozen) return [const Color(0xFF5AC8FA), const Color(0xFF0A84FF)];
    if (c.isExceeded) return [const Color(0xFFFF453A), const Color(0xFFC0392B)];
    if (c.balance < c.limit * 0.2) return [const Color(0xFFFF9F0A), const Color(0xFFFF6B00)];
    return [const Color(0xFF34C759), const Color(0xFF248A3D)];
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textColor = dark ? Colors.white : const Color(0xFF1C1C1E);
    final subTextColor = dark ? Colors.white70 : Colors.black54;
    final maxSpent = widget.categories.fold<double>(
      0,
      (max, c) {
        final spent = (c.limit - c.balance).clamp(0.0, c.limit);
        return spent > max ? spent : max;
      },
    );

    if (maxSpent == 0) {
      return Center(
        child: Text('Нет расходов', 
          style: TextStyle(color: subTextColor, fontSize: 14)),
      );
    }

    return SizedBox(
      height: 240,
      child: Column(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: _ChartPainter(
                    categories: widget.categories,
                    maxSpent: maxSpent,
                    progress: _animation.value,
                    gradients: widget.categories.map(_gradientFor).toList(),
                    textColor: textColor,
                    dark: dark,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: widget.categories.map((c) {
              final colors = _gradientFor(c);
              return SizedBox(
                width: 90,
                child: Column(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: colors),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<Category> categories;
  final double maxSpent;
  final double progress;
  final List<List<Color>> gradients;
  final Color textColor;
  final bool dark;

  _ChartPainter({
    required this.categories,
    required this.maxSpent,
    required this.progress,
    required this.gradients,
    required this.textColor,
    required this.dark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = size.width / categories.length * 0.55;
    final spacing = size.width / categories.length * 0.45;
    // Оставляем 20% сверху для подписей сумм, 10% снизу для отступа
    final topPadding = size.height * 0.25;
    final bottomPadding = size.height * 0.05;
    final maxHeight = size.height - topPadding - bottomPadding;

    for (int i = 0; i < categories.length; i++) {
      final c = categories[i];
      final spent = (c.limit - c.balance).clamp(0.0, c.limit);
      final barHeight = (spent / maxSpent) * maxHeight * progress;

      final x = i * (barWidth + spacing) + spacing / 2;
      final y = size.height - bottomPadding - barHeight;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(10),
      );

      // Градиентный столбец с цветным свечением
      final paint = Paint()
        ..shader = LinearGradient(
          colors: gradients[i],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(x, y, barWidth, barHeight))
        ..style = PaintingStyle.fill;

      // Тень-свечение
      final shadowPaint = Paint()
        ..color = gradients[i].first.withOpacity(dark ? 0.4 : 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawRRect(rect, shadowPaint);
      canvas.drawRRect(rect, paint);

      // Сумма над столбцом
      final textPainter = TextPainter(
        text: TextSpan(
          text: '${spent.toStringAsFixed(0)}',
          style: TextStyle(
            color: textColor,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x + (barWidth - textPainter.width) / 2, y - 20),
      );
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.maxSpent != maxSpent;
  }
}