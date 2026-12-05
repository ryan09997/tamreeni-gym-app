// خريطة الجسم (أمام وخلف) مرسومة بالكود: تلوّن العضلات العاملة،
// ويمكن الضغط على عضلة لاختيارها.
import 'package:flutter/material.dart';

import '../ui/theme.dart';

class _Region {
  final String muscle;
  final Rect rect; // في مساحة 100×220
  final bool oval;
  const _Region(this.muscle, this.rect, {this.oval = true});
}

Rect _c(double x, double y, double w, double h) => Rect.fromCenter(center: Offset(x, y), width: w, height: h);

List<_Region> _pair(String m, double x, double y, double w, double h, {bool oval = true}) =>
    [_Region(m, _c(x, y, w, h), oval: oval), _Region(m, _c(100 - x, y, w, h), oval: oval)];

final _front = <_Region>[
  ..._pair('shoulders', 30, 43, 15, 12),
  ..._pair('chest', 41, 54, 19, 15),
  ..._pair('biceps', 24, 66, 9, 20),
  ..._pair('forearms', 20, 92, 8, 24),
  _Region('abs', _c(50, 82, 15, 38), oval: false),
  ..._pair('obliques', 38, 84, 7, 26),
  ..._pair('quads', 40, 138, 13, 44),
  ..._pair('adductors', 47, 128, 5, 22),
  ..._pair('calves', 40, 186, 8, 30),
];

final _back = <_Region>[
  _Region('traps', _c(50, 40, 24, 14)),
  ..._pair('shoulders', 30, 45, 14, 12),
  ..._pair('triceps', 24, 66, 9, 20),
  ..._pair('forearms', 20, 92, 8, 24),
  ..._pair('lats', 39, 68, 13, 26),
  _Region('middle_back', _c(50, 60, 10, 22), oval: false),
  _Region('lower_back', _c(50, 88, 16, 16), oval: false),
  ..._pair('glutes', 43, 112, 15, 17),
  ..._pair('hamstrings', 41, 146, 12, 36),
  ..._pair('calves', 41, 186, 9, 28),
];

class BodyMap extends StatelessWidget {
  final Set<String> primary, secondary, selected;
  final ValueChanged<String>? onTap;
  final double height;
  const BodyMap({
    super.key,
    this.primary = const {},
    this.secondary = const {},
    this.selected = const {},
    this.onTap,
    this.height = 220,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget view(List<_Region> regions, String label) => Column(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onTapUp: onTap == null
                ? null
                : (d) {
                    final scale = height / 220;
                    final p = Offset(d.localPosition.dx / scale, d.localPosition.dy / scale);
                    for (final r in regions.reversed) {
                      if (r.rect.inflate(2).contains(p)) return onTap!(r.muscle);
                    }
                  },
            child: CustomPaint(
              size: Size(height * 100 / 220, height),
              painter: _BodyPainter(regions, primary, secondary, selected, c),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: context.t.labelSmall),
        ]);
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      view(_front, 'الأمام'),
      SizedBox(width: height * 0.12),
      view(_back, 'الخلف'),
    ]);
  }
}

class _BodyPainter extends CustomPainter {
  final List<_Region> regions;
  final Set<String> primary, secondary, selected;
  final AppColors c;
  _BodyPainter(this.regions, this.primary, this.secondary, this.selected, this.c);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.height / 220);
    final body = Paint()..color = c.cardStrong;
    // الهيكل: رأس، رقبة، جذع، ذراعان، رجلان
    canvas.drawCircle(const Offset(50, 16), 11, body);
    canvas.drawRRect(RRect.fromRectAndRadius(_c(50, 31, 10, 8), const Radius.circular(3)), body);
    canvas.drawRRect(RRect.fromRectAndRadius(_c(50, 72, 40, 66), const Radius.circular(14)), body);
    for (final x in [23.0, 77.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(_c(x, 75, 11, 58), const Radius.circular(6)), body);
      canvas.drawCircle(Offset(x < 50 ? 19 : 81, 108), 5, body);
    }
    for (final x in [41.0, 59.0]) {
      canvas.drawRRect(RRect.fromRectAndRadius(_c(x, 158, 16, 104), const Radius.circular(8)), body);
    }
    for (final r in regions) {
      final m = r.muscle;
      final color = selected.contains(m)
          ? c.accent
          : primary.contains(m)
              ? c.accent
              : secondary.contains(m)
                  ? c.accent.withValues(alpha: 0.45)
                  : c.inkMuted.withValues(alpha: 0.22);
      final p = Paint()..color = color;
      if (r.oval) {
        canvas.drawOval(r.rect, p);
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(r.rect, const Radius.circular(4)), p);
      }
      if (selected.contains(m)) {
        final o = Paint()
          ..color = c.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
        r.oval ? canvas.drawOval(r.rect, o) : canvas.drawRRect(RRect.fromRectAndRadius(r.rect, const Radius.circular(4)), o);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BodyPainter old) =>
      old.primary != primary || old.secondary != secondary || old.selected != selected || old.c != c;
}
