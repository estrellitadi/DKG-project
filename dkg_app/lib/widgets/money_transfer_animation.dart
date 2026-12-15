import 'package:flutter/material.dart';

class MoneyTransferAnimation {
  static void play({
    required BuildContext context,
    required GlobalKey fromKey,
    required GlobalKey toKey,
    required double amount,
    Duration duration = const Duration(milliseconds: 1200),
  }) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    final fromBox = fromKey.currentContext?.findRenderObject() as RenderBox?;
    final toBox = toKey.currentContext?.findRenderObject() as RenderBox?;
    if (fromBox == null || toBox == null) return;

    final fromPos = fromBox.localToGlobal(Offset.zero);
    final toPos = toBox.localToGlobal(Offset.zero);

    final start = Offset(
      fromPos.dx + fromBox.size.width / 2,
      fromPos.dy + fromBox.size.height / 2,
    );
    final end = Offset(
      toPos.dx + toBox.size.width / 2,
      toPos.dy + toBox.size.height / 2,
    );

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _FlyingCoin(
        start: start,
        end: end,
        amount: amount,
        duration: duration,
        onDone: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _FlyingCoin extends StatefulWidget {
  final Offset start;
  final Offset end;
  final double amount;
  final Duration duration;
  final VoidCallback onDone;

  const _FlyingCoin({
    required this.start,
    required this.end,
    required this.amount,
    required this.duration,
    required this.onDone,
  });

  @override
  State<_FlyingCoin> createState() => _FlyingCoinState();
}

class _FlyingCoinState extends State<_FlyingCoin>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );
    _progress = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _controller.forward().then((_) {
      Future.delayed(const Duration(milliseconds: 100), widget.onDone);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, child) {
        final t = _progress.value;
        final midY = (widget.start.dy + widget.end.dy) / 2 - 80;
        final x = widget.start.dx + (widget.end.dx - widget.start.dx) * t;
        final y = _bezier(widget.start.dy, midY, widget.end.dy, t);
        final scale = 1.0 + 0.3 * (1 - (t - 0.5).abs() * 2);
        final opacity = t < 0.85 ? 1.0 : (1.0 - (t - 0.85) / 0.15);

        return Positioned(
          left: x - 40,
          top: y - 20,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: scale,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.amber.shade400,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withOpacity(0.6),
                      blurRadius: 16,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Text(
                  '${widget.amount.toStringAsFixed(0)} ₽',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  double _bezier(double p0, double p1, double p2, double t) {
    final mt = 1 - t;
    return mt * mt * p0 + 2 * mt * t * p1 + t * t * p2;
  }
}