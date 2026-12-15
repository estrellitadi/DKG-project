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
      duration: const Duration(milliseconds: 800),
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

  Color _colorFor(Category c) {
    if (c.isFrozen) return Colors.blueGrey.shade400;
    if (c.isExceeded) return Colors.red.shade400;
    if (c.balance < c.limit * 0.2) return Colors.orange.shade400;
    return Colors.green.shade400;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textColor = dark ? Colors.white : Colors.black87;
    final subTextColor = dark ? Colors.white70 : Colors.black54;
    final maxSpent = widget.categories.fold<double>(
      0,
      (max, c) {
        final spent = (c.limit - c.balance).clamp(0.0, c.limit);
        return spent > max ? spent : max;
      },
    );

    if (maxSpent == 0) {
      return Text('Нет расходов', style: TextStyle(color: subTextColor));
    }

    return SizedBox(
      height: 220,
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
                    colors: widget.categories.map(_colorFor).toList(),
                    textColor: textColor,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: widget.categories.map((c) {
              return SizedBox(
                width: 80,
                child: Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: textColor,
                  ),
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
  final List<Color> colors;
  final Color textColor;

  _ChartPainter({
    required this.categories,
    required this.maxSpent,
    required this.progress,
    required this.colors,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = size.width / categories.length * 0.5;
    final spacing = size.width / categories.length * 0.5;
    final maxHeight = size.height;

    for (int i = 0; i < categories.length; i++) {
      final c = categories[i];
      final spent = (c.limit - c.balance).clamp(0.0, c.limit);
      final barHeight = (spent / maxSpent) * maxHeight * progress;

      final x = i * (barWidth + spacing) + spacing / 2;
      final y = maxHeight - barHeight;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(6),
      );

      final paint = Paint()
        ..shader = LinearGradient(
          colors: [colors[i], colors[i].withOpacity(0.7)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(x, y, barWidth, barHeight))
        ..style = PaintingStyle.fill;

      canvas.drawRRect(rect, paint);

      // Сумма над столбцом — адаптивный цвет
      final textPainter = TextPainter(
        text: TextSpan(
          text: '${spent.toStringAsFixed(0)}',
          style: TextStyle(
            color: textColor,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x + (barWidth - textPainter.width) / 2, y - 16),
      );
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.maxSpent != maxSpent;
  }
}