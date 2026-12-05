// رسوم متحركة مدمجة للحركات: شخص مرسوم بخطوط بسيطة (منظر جانبي) يتحرك بين وضعيات.
// كل الرسوم في مربع 100×100، والأرض عند y=92. لا ملفات ولا إنترنت.
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// وضعية واحدة. الأطراف "القريبة" (N) تُرسم داكنة، و"البعيدة" (F) أفتح.
/// إن لم تُحدَّد البعيدة فهي نفس القريبة.
class Pose {
  final Offset head, sh, hip, eN, wN, kN, aN;
  final Offset eF, wF, kF, aF;
  const Pose({
    required this.head,
    required this.sh,
    required this.hip,
    required this.eN,
    required this.wN,
    required this.kN,
    required this.aN,
    Offset? eF,
    Offset? wF,
    Offset? kF,
    Offset? aF,
  })  : eF = eF ?? eN,
        wF = wF ?? wN,
        kF = kF ?? kN,
        aF = aF ?? aN;

  Pose up(double dy) => Pose(
        head: head.translate(0, -dy),
        sh: sh.translate(0, -dy),
        hip: hip.translate(0, -dy),
        eN: eN.translate(0, -dy),
        wN: wN.translate(0, -dy),
        kN: kN.translate(0, -dy),
        aN: aN.translate(0, -dy),
        eF: eF.translate(0, -dy),
        wF: wF.translate(0, -dy),
        kF: kF.translate(0, -dy),
        aF: aF.translate(0, -dy),
      );

  static Pose lerp(Pose a, Pose b, double t) {
    Offset l(Offset x, Offset y) => Offset.lerp(x, y, t)!;
    return Pose(
      head: l(a.head, b.head),
      sh: l(a.sh, b.sh),
      hip: l(a.hip, b.hip),
      eN: l(a.eN, b.eN),
      wN: l(a.wN, b.wN),
      kN: l(a.kN, b.kN),
      aN: l(a.aN, b.aN),
      eF: l(a.eF, b.eF),
      wF: l(a.wF, b.wF),
      kF: l(a.kF, b.kF),
      aF: l(a.aF, b.aF),
    );
  }
}

enum Prop { floor, bar, lowBar, handles, chair, wall, wallLeft, couch, rope }

class FigureAnim {
  final List<Pose> frames;
  /// مدة الانتقال من كل وضعية إلى التالية (بالمللي ثانية)، والأخيرة تعود للأولى.
  final List<int> ms;
  final Set<Prop> props;
  const FigureAnim(this.frames, this.ms, {this.props = const {Prop.floor}});
  int get total => ms.fold(0, (a, b) => a + b);
}

typedef O = Offset;

// ---------- وضعيات أساسية ----------
const _stand = Pose(
  head: Offset(50, 12),
  sh: Offset(50, 24),
  hip: Offset(50, 52),
  eN: Offset(51, 38),
  wN: Offset(52, 51),
  kN: Offset(50, 71),
  aN: Offset(50, 90),
);
const _standArmsFwd = Pose(
  head: Offset(51, 12),
  sh: Offset(50, 24),
  hip: Offset(50, 52),
  eN: Offset(62, 25),
  wN: Offset(75, 25),
  kN: Offset(51, 71),
  aN: Offset(50, 90),
);
const _squatLow = Pose(
  head: Offset(57, 32),
  sh: Offset(53, 43),
  hip: Offset(36, 66),
  eN: Offset(65, 43),
  wN: Offset(78, 42),
  kN: Offset(56, 67),
  aN: Offset(50, 90),
);
const _pushTop = Pose(
  head: Offset(83, 61),
  sh: Offset(74, 66),
  hip: Offset(46, 76),
  eN: Offset(74, 77),
  wN: Offset(74, 87),
  kN: Offset(30, 82),
  aN: Offset(14, 88),
);
const _pushLow = Pose(
  head: Offset(84, 75),
  sh: Offset(74, 79),
  hip: Offset(46, 83),
  eN: Offset(64, 80),
  wN: Offset(74, 87),
  kN: Offset(30, 86),
  aN: Offset(14, 89),
);
const _hang = Pose(
  head: Offset(50, 16),
  sh: Offset(50, 23),
  hip: Offset(50, 50),
  eN: Offset(51, 13),
  wN: Offset(50, 5),
  kN: Offset(50, 68),
  aN: Offset(50, 86),
);
const _lieBack = Pose(
  head: Offset(14, 84),
  sh: Offset(24, 86),
  hip: Offset(50, 86),
  eN: Offset(34, 89),
  wN: Offset(44, 89),
  kN: Offset(64, 70),
  aN: Offset(70, 90),
);

final Map<String, FigureAnim> figureAnims = {
  'squat': const FigureAnim([_standArmsFwd, _squatLow], [1300, 1300]),
  'tempo_squat': const FigureAnim([_standArmsFwd, _squatLow, _squatLow], [3000, 1000, 1000]),
  'box_squat': FigureAnim([
    _standArmsFwd,
    const Pose(
        head: O(56, 30),
        sh: O(52, 41),
        hip: O(34, 62),
        eN: O(64, 41),
        wN: O(77, 40),
        kN: O(54, 64),
        aN: O(50, 90)),
  ], const [1400, 1400], props: const {Prop.floor, Prop.chair}),
  'reverse_lunge': FigureAnim([
    _stand,
    const Pose(
      head: O(48, 25),
      sh: O(48, 36),
      hip: O(48, 63),
      eN: O(47, 49),
      wN: O(49, 61),
      kN: O(64, 66),
      aN: O(64, 90),
      kF: O(38, 86),
      aF: O(22, 89),
    ),
  ], const [1300, 1300]),
  'glute_bridge': FigureAnim([
    _lieBack,
    const Pose(
        head: O(14, 84), sh: O(24, 86), hip: O(48, 71), eN: O(34, 89), wN: O(44, 89), kN: O(64, 66), aN: O(70, 90)),
  ], const [1100, 1300]),
  'single_bridge': FigureAnim([
    const Pose(
        head: O(14, 84),
        sh: O(24, 86),
        hip: O(50, 86),
        eN: O(34, 89),
        wN: O(44, 89),
        kN: O(65, 79),
        aN: O(81, 74),
        kF: O(64, 70),
        aF: O(70, 90)),
    const Pose(
        head: O(14, 84),
        sh: O(24, 86),
        hip: O(48, 71),
        eN: O(34, 89),
        wN: O(44, 89),
        kN: O(64, 62),
        aN: O(80, 56),
        kF: O(64, 66),
        aF: O(70, 90)),
  ], const [1200, 1300]),
  'sl_rdl': FigureAnim([
    _stand,
    const Pose(
      head: O(85, 47),
      sh: O(76, 50),
      hip: O(50, 55),
      eN: O(76, 62),
      wN: O(76, 73),
      kN: O(52, 73),
      aN: O(50, 90),
      kF: O(32, 55),
      aF: O(15, 54),
    ),
  ], const [1600, 1600]),
  'good_morning': FigureAnim([
    const Pose(head: O(50, 12), sh: O(50, 24), hip: O(50, 52), eN: O(58, 18), wN: O(52, 12), kN: O(51, 71), aN: O(50, 90)),
    const Pose(head: O(81, 41), sh: O(73, 46), hip: O(46, 56), eN: O(76, 38), wN: O(80, 41), kN: O(50, 73), aN: O(50, 90)),
  ], const [1500, 1500]),
  'pushup': const FigureAnim([_pushTop, _pushLow], [1100, 1100], props: {Prop.floor, Prop.handles}),
  'close_pushup': const FigureAnim([_pushTop, _pushLow], [1200, 1200], props: {Prop.floor, Prop.handles}),
  'knee_pushup': FigureAnim([
    const Pose(head: O(83, 61), sh: O(74, 66), hip: O(50, 78), eN: O(74, 77), wN: O(74, 87), kN: O(34, 88), aN: O(20, 80)),
    const Pose(head: O(84, 75), sh: O(74, 79), hip: O(50, 84), eN: O(64, 80), wN: O(74, 87), kN: O(34, 88), aN: O(20, 80)),
  ], const [1100, 1100], props: const {Prop.floor, Prop.handles}),
  'incline_pushup': FigureAnim([
    const Pose(head: O(80, 47), sh: O(72, 52), hip: O(46, 70), eN: O(74, 60), wN: O(76, 69), kN: O(30, 80), aN: O(14, 90)),
    const Pose(head: O(81, 59), sh: O(72, 64), hip: O(45, 77), eN: O(62, 64), wN: O(76, 69), kN: O(29, 84), aN: O(14, 90)),
  ], const [1100, 1100], props: const {Prop.floor, Prop.couch}),
  'wall_pushup': FigureAnim([
    const Pose(head: O(64, 17), sh: O(60, 28), hip: O(52, 55), eN: O(70, 29), wN: O(80, 30), kN: O(48, 73), aN: O(44, 90)),
    const Pose(head: O(70, 18), sh: O(67, 29), hip: O(56, 56), eN: O(70, 40), wN: O(80, 30), kN: O(50, 73), aN: O(44, 90)),
  ], const [1100, 1100], props: const {Prop.floor, Prop.wall}),
  'pike_pushup': FigureAnim([
    const Pose(head: O(71, 77), sh: O(67, 71), hip: O(48, 50), eN: O(70, 80), wN: O(72, 88), kN: O(38, 70), aN: O(30, 90)),
    const Pose(head: O(73, 86), sh: O(65, 79), hip: O(47, 55), eN: O(61, 85), wN: O(72, 88), kN: O(38, 72), aN: O(30, 90)),
  ], const [1300, 1300]),
  'plank': FigureAnim([
    const Pose(head: O(80, 72), sh: O(72, 76), hip: O(46, 80), eN: O(72, 88), wN: O(86, 88), kN: O(30, 84), aN: O(14, 88)),
    const Pose(head: O(80, 71), sh: O(72, 75.5), hip: O(46, 79), eN: O(72, 88), wN: O(86, 88), kN: O(30, 84), aN: O(14, 88)),
  ], const [1600, 1600]),
  'shoulder_tap': FigureAnim([
    _pushTop,
    const Pose(
      head: O(83, 61),
      sh: O(74, 66),
      hip: O(46, 76),
      eN: O(81, 74),
      wN: O(73, 67),
      eF: O(74, 77),
      wF: O(74, 87),
      kN: O(30, 82),
      aN: O(14, 88),
    ),
  ], const [600, 600]),
  'side_plank': FigureAnim([
    const Pose(
        head: O(77, 62),
        sh: O(70, 68),
        hip: O(48, 78),
        eN: O(70, 88),
        wN: O(84, 88),
        eF: O(60, 64),
        wF: O(52, 72),
        kN: O(31, 83),
        aN: O(14, 88)),
    const Pose(
        head: O(77, 61),
        sh: O(70, 67),
        hip: O(48, 75),
        eN: O(70, 88),
        wN: O(84, 88),
        eF: O(60, 63),
        wF: O(52, 70),
        kN: O(31, 82),
        aN: O(14, 88)),
  ], const [1500, 1500]),
  'dead_bug': FigureAnim([
    const Pose(
      head: O(14, 84),
      sh: O(24, 85),
      hip: O(50, 86),
      eN: O(26, 72),
      wN: O(28, 60),
      kN: O(50, 70),
      aN: O(64, 70),
    ),
    const Pose(
      head: O(14, 84),
      sh: O(24, 85),
      hip: O(50, 86),
      eN: O(14, 78),
      wN: O(4, 76),
      eF: O(26, 72),
      wF: O(28, 60),
      kN: O(50, 70),
      aN: O(64, 70),
      kF: O(64, 82),
      aF: O(80, 84),
    ),
  ], const [1300, 1300]),
  'superman': FigureAnim([
    const Pose(head: O(80, 85), sh: O(70, 88), hip: O(46, 88), eN: O(82, 89), wN: O(94, 89), kN: O(30, 88), aN: O(14, 88)),
    const Pose(head: O(80, 79), sh: O(70, 84), hip: O(46, 88), eN: O(82, 80), wN: O(94, 76), kN: O(30, 86), aN: O(14, 81)),
  ], const [1200, 1500]),
  'bird_dog': FigureAnim([
    const Pose(head: O(76, 64), sh: O(68, 70), hip: O(40, 70), eN: O(68, 79), wN: O(68, 88), kN: O(40, 88), aN: O(26, 88)),
    const Pose(
      head: O(77, 63),
      sh: O(68, 70),
      hip: O(40, 70),
      eN: O(80, 68),
      wN: O(92, 66),
      eF: O(68, 79),
      wF: O(68, 88),
      kN: O(40, 88),
      aN: O(26, 88),
      kF: O(26, 70),
      aF: O(11, 70),
    ),
  ], const [1300, 1300]),
  'dead_hang': FigureAnim([_hang, _hang.up(1.5)], const [1800, 1800], props: const {Prop.floor, Prop.bar}),
  'scap_pull': FigureAnim([
    _hang,
    const Pose(head: O(50, 11), sh: O(50, 18), hip: O(50, 45), eN: O(51, 11), wN: O(50, 5), kN: O(50, 63), aN: O(50, 81)),
  ], const [1100, 1100], props: const {Prop.floor, Prop.bar}),
  'assisted_pullup': FigureAnim(_pullFrames, const [1500, 1500], props: const {Prop.floor, Prop.lowBar, Prop.chair}),
  'negative_pullup':
      FigureAnim([_pullFrames[1], _pullFrames[0]], const [4500, 900], props: const {Prop.floor, Prop.lowBar, Prop.chair}),
  'hanging_knee': FigureAnim([
    _hang,
    const Pose(head: O(50, 16), sh: O(50, 23), hip: O(51, 49), eN: O(51, 13), wN: O(50, 5), kN: O(65, 44), aN: O(64, 62)),
  ], const [1300, 1300], props: const {Prop.floor, Prop.bar}),
  'lying_knee': FigureAnim([
    const Pose(head: O(14, 84), sh: O(24, 86), hip: O(50, 86), eN: O(34, 89), wN: O(44, 89), kN: O(66, 86), aN: O(82, 86)),
    const Pose(head: O(14, 84), sh: O(24, 86), hip: O(50, 86), eN: O(34, 89), wN: O(44, 89), kN: O(48, 66), aN: O(64, 71)),
  ], const [1200, 1200]),
  'jump_rope': FigureAnim([
    const Pose(head: O(50, 10), sh: O(50, 22), hip: O(50, 50), eN: O(44, 36), wN: O(38, 48), kN: O(50, 69), aN: O(50, 87)),
    const Pose(head: O(50, 12), sh: O(50, 24), hip: O(50, 52), eN: O(44, 38), wN: O(38, 50), kN: O(51, 71), aN: O(50, 90)),
  ], const [220, 220], props: const {Prop.floor, Prop.rope}),
  'march': FigureAnim([
    const Pose(
        head: O(50, 12),
        sh: O(50, 24),
        hip: O(50, 52),
        eN: O(44, 37),
        wN: O(42, 49),
        eF: O(57, 36),
        wF: O(62, 44),
        kN: O(63, 60),
        aN: O(60, 78),
        kF: O(50, 71),
        aF: O(50, 90)),
    const Pose(
        head: O(50, 12),
        sh: O(50, 24),
        hip: O(50, 52),
        eN: O(57, 36),
        wN: O(62, 44),
        eF: O(44, 37),
        wF: O(42, 49),
        kN: O(50, 71),
        aN: O(50, 90),
        kF: O(63, 60),
        aF: O(60, 78)),
  ], const [500, 500]),
  'jog': FigureAnim([
    const Pose(
        head: O(51, 11),
        sh: O(51, 23),
        hip: O(50, 51),
        eN: O(43, 33),
        wN: O(46, 43),
        eF: O(58, 34),
        wF: O(64, 28),
        kN: O(60, 64),
        aN: O(54, 80),
        kF: O(50, 70),
        aF: O(50, 89)),
    const Pose(
        head: O(51, 11),
        sh: O(51, 23),
        hip: O(50, 51),
        eN: O(58, 34),
        wN: O(64, 28),
        eF: O(43, 33),
        wF: O(46, 43),
        kN: O(50, 70),
        aN: O(50, 89),
        kF: O(60, 64),
        aF: O(54, 80)),
  ], const [320, 320]),
  'wall_sit': FigureAnim([
    const Pose(head: O(29, 28), sh: O(29, 40), hip: O(29, 66), eN: O(36, 54), wN: O(44, 62), kN: O(49, 66), aN: O(49, 90)),
    const Pose(head: O(29, 28.5), sh: O(29, 40.5), hip: O(29, 66), eN: O(36, 54), wN: O(44, 62), kN: O(49, 66), aN: O(49, 90)),
  ], const [1500, 1500], props: const {Prop.floor, Prop.wallLeft}),
  'calf_raise': FigureAnim([_stand, _stand.up(4)], const [900, 900]),
  'arm_circles': FigureAnim([
    const Pose(head: O(50, 12), sh: O(50, 24), hip: O(50, 52), eN: O(56, 13), wN: O(60, 2), kN: O(50, 71), aN: O(50, 90)),
    const Pose(head: O(50, 12), sh: O(50, 24), hip: O(50, 52), eN: O(63, 25), wN: O(76, 26), kN: O(50, 71), aN: O(50, 90)),
    const Pose(head: O(50, 12), sh: O(50, 24), hip: O(50, 52), eN: O(52, 38), wN: O(54, 51), kN: O(50, 71), aN: O(50, 90)),
    const Pose(head: O(50, 12), sh: O(50, 24), hip: O(50, 52), eN: O(38, 27), wN: O(26, 26), kN: O(50, 71), aN: O(50, 90)),
  ], const [450, 450, 450, 450]),
  'hip_circles': FigureAnim([
    const Pose(head: O(51, 12), sh: O(51, 24), hip: O(46, 52), eN: O(42, 38), wN: O(46, 50), kN: O(49, 71), aN: O(50, 90)),
    const Pose(head: O(49, 12), sh: O(49, 24), hip: O(54, 52), eN: O(46, 38), wN: O(52, 50), kN: O(51, 71), aN: O(50, 90)),
  ], const [900, 900]),
  'joint_rolls': FigureAnim([
    const Pose(head: O(47, 13), sh: O(50, 24), hip: O(50, 52), eN: O(51, 38), wN: O(52, 51), kN: O(50, 71), aN: O(50, 90)),
    const Pose(head: O(53, 13), sh: O(50, 22), hip: O(50, 52), eN: O(51, 36), wN: O(52, 49), kN: O(50, 71), aN: O(50, 90)),
  ], const [1000, 1000]),
};

const List<Pose> _pullFrames = [
  Pose(head: O(50, 28), sh: O(50, 35), hip: O(50, 60), eN: O(51, 25), wN: O(50, 15), kN: O(59, 69), aN: O(52, 80)),
  Pose(head: O(52, 9), sh: O(50, 19), hip: O(50, 44), eN: O(41, 24), wN: O(50, 15), kN: O(57, 60), aN: O(52, 80)),
];

/// يرسم الحركة متحركة في مربع. [speed] أكبر = أسرع.
class ExerciseFigure extends StatefulWidget {
  final String animKey;
  final double size;
  final bool playing;
  const ExerciseFigure({super.key, required this.animKey, this.size = 160, this.playing = true});

  @override
  State<ExerciseFigure> createState() => _ExerciseFigureState();
}

class _ExerciseFigureState extends State<ExerciseFigure> with SingleTickerProviderStateMixin {
  late AnimationController _c;

  FigureAnim get _anim => figureAnims[widget.animKey] ?? figureAnims['squat']!;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: Duration(milliseconds: _anim.total));
    if (widget.playing) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant ExerciseFigure old) {
    super.didUpdateWidget(old);
    if (old.animKey != widget.animKey) {
      _c.duration = Duration(milliseconds: _anim.total);
      _c.reset();
    }
    if (widget.playing && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.playing && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: widget.size,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            painter: _FigurePainter(
              anim: _anim,
              t: _c.value,
              ink: scheme.onSurface,
              accent: scheme.primary,
              far: scheme.onSurfaceVariant.withValues(alpha: 0.45),
              prop: scheme.outline,
            ),
          ),
        ),
      ),
    );
  }
}

class _FigurePainter extends CustomPainter {
  final FigureAnim anim;
  final double t;
  final Color ink, accent, far, prop;
  _FigurePainter({
    required this.anim,
    required this.t,
    required this.ink,
    required this.accent,
    required this.far,
    required this.prop,
  });

  (Pose, double) _current() {
    final total = anim.total;
    var ms = t * total;
    for (var i = 0; i < anim.frames.length; i++) {
      final d = anim.ms[i % anim.ms.length];
      if (ms <= d || i == anim.frames.length - 1) {
        final a = anim.frames[i];
        final b = anim.frames[(i + 1) % anim.frames.length];
        final p = (ms / d).clamp(0.0, 1.0);
        return (Pose.lerp(a, b, Curves.easeInOut.transform(p)), t);
      }
      ms -= d;
    }
    return (anim.frames.first, t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    final (p, _) = _current();
    final propPaint = Paint()
      ..color = prop
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final propFill = Paint()..color = prop.withValues(alpha: 0.55);

    // الأدوات
    if (anim.props.contains(Prop.floor)) canvas.drawLine(const Offset(4, 92), const Offset(96, 92), propPaint);
    if (anim.props.contains(Prop.bar)) canvas.drawLine(const Offset(28, 4.5), const Offset(72, 4.5), propPaint..strokeWidth = 3);
    if (anim.props.contains(Prop.lowBar)) {
      canvas.drawLine(const Offset(28, 14.5), const Offset(72, 14.5), propPaint..strokeWidth = 3);
    }
    if (anim.props.contains(Prop.wall)) canvas.drawLine(const Offset(82, 4), const Offset(82, 92), propPaint..strokeWidth = 3);
    if (anim.props.contains(Prop.wallLeft)) {
      canvas.drawLine(const Offset(24, 4), const Offset(24, 92), propPaint..strokeWidth = 3);
    }
    if (anim.props.contains(Prop.chair)) {
      final isBox = anim.props.contains(Prop.lowBar);
      final seatY = isBox ? 80.5 : 64.5;
      final x0 = isBox ? 40.0 : 20.0, x1 = isBox ? 64.0 : 38.0;
      canvas.drawRRect(RRect.fromLTRBR(x0, seatY, x1, seatY + 3, const Radius.circular(1.5)), propFill);
      canvas.drawLine(Offset(x0 + 2, seatY + 3), Offset(x0 + 2, 92), propPaint..strokeWidth = 2);
      canvas.drawLine(Offset(x1 - 2, seatY + 3), Offset(x1 - 2, 92), propPaint);
    }
    if (anim.props.contains(Prop.couch)) {
      canvas.drawRRect(RRect.fromLTRBR(66, 70, 98, 92, const Radius.circular(3)), propFill);
    }
    if (anim.props.contains(Prop.handles)) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(p.wN.dx, 89.5), width: 8, height: 5),
              const Radius.circular(1.5)),
          propFill);
    }
    if (anim.props.contains(Prop.rope)) {
      // الحبل: قوس من اليدين يدور حول الجسم
      final phase = (t * 2 * math.pi * 2);
      final cy = lerpDouble(-8, 99, (math.cos(phase) + 1) / 2)!;
      final path = Path()
        ..moveTo(p.wN.dx, p.wN.dy)
        ..quadraticBezierTo(math.cos(phase) > 0 ? 58 : 66, cy, 62, p.wN.dy);
      canvas.drawPath(path, Paint()
        ..color = accent.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4);
    }

    final farPaint = Paint()
      ..color = far
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final nearPaint = Paint()
      ..color = ink
      ..strokeWidth = 5.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final bodyPaint = Paint()
      ..color = accent
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    void limb(Offset a, Offset b, Offset c, Paint paint) {
      canvas.drawPath(Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(c.dx, c.dy), paint);
    }

    // الأطراف البعيدة أولًا
    limb(p.sh, p.eF, p.wF, farPaint);
    limb(p.hip, p.kF, p.aF, farPaint);
    // الجذع
    canvas.drawLine(p.sh, p.hip, bodyPaint);
    // الأطراف القريبة
    limb(p.hip, p.kN, p.aN, nearPaint);
    limb(p.sh, p.eN, p.wN, nearPaint);
    // الرأس
    canvas.drawCircle(p.head, 5.6, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _FigurePainter old) =>
      old.t != t || old.anim != anim || old.ink != ink || old.accent != accent;
}
