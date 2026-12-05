// حلقات النشاط على طريقة Apple Fitness: ثلاث حلقات متداخلة تمتلئ بحركة ناعمة.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui/theme.dart';

class RingData {
  final double value; // 0..1 وقد يتجاوز 1
  final Color color;
  final String label, text;
  final IconData icon;
  const RingData({required this.value, required this.color, required this.label, required this.text, required this.icon});
}

class ActivityRings extends StatelessWidget {
  final List<RingData> rings;
  final double size;
  const ActivityRings({super.key, required this.rings, this.size = 150});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, t, __) => CustomPaint(
        size: Size.square(size),
        painter: _RingsPainter(rings, t, Theme.of(context).brightness == Brightness.dark),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  final List<RingData> rings;
  final double t;
  final bool dark;
  _RingsPainter(this.rings, this.t, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final stroke = size.width * 0.105;
    final gap = stroke * 0.18;
    for (var i = 0; i < rings.length; i++) {
      final r = rings[i];
      final radius = size.width / 2 - stroke / 2 - i * (stroke + gap);
      if (radius <= stroke / 2) break;
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = r.color.withValues(alpha: dark ? 0.22 : 0.16),
      );
      final v = (r.value.clamp(0.0, 2.0)) * t;
      if (v <= 0.001) continue;
      final sweep = 2 * math.pi * v;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.max(sweep, 0.01),
          colors: [Color.lerp(r.color, Colors.black, 0.12)!, r.color],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect);
      canvas.drawArc(rect, -math.pi / 2, sweep, false, p);
    }
  }

  @override
  bool shouldRepaint(covariant _RingsPainter old) => old.t != t || old.rings != rings;
}

/// بطاقة الحلقات مع الأرقام بجانبها.
class RingsCard extends StatelessWidget {
  final List<RingData> rings;
  final VoidCallback? onTap;
  const RingsCard({super.key, required this.rings, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(children: [
      ActivityRings(rings: rings, size: 132),
      const SizedBox(width: 18),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final r in rings)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.label, style: context.t.labelMedium?.copyWith(color: c.inkMuted)),
                Text(r.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.t.titleLarge?.copyWith(color: Theme.of(context).brightness == Brightness.dark ? r.color : Color.lerp(r.color, Colors.black, 0.28), fontWeight: FontWeight.w700, height: 1.2)),
              ]),
            ),
        ]),
      ),
    ]);
  }
}
