// وضع الجلسة: حركة واحدة في الشاشة، ومؤقتات بصوت خفيف، وراحة دائرية، وملخص في النهاية.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../anim/figure.dart';
import '../core/sound.dart';
import '../data/db.dart';
import '../logic/calc.dart';
import '../logic/dates.dart';
import '../logic/pain.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';

enum _Phase { ready, countdown, work, rest }

class SessionScreen extends StatefulWidget {
  final AppDb db;
  final PlanDay day;
  final List<Resolved> items;
  final int week;
  const SessionScreen({super.key, required this.db, required this.day, required this.items, required this.week});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late final List<Resolved> _items = widget.items.where((r) => !r.skipped).toList();
  late final Map<int, Exercise> _swapped = {};
  WorkoutSession? _session;
  final Map<String, List<WorkoutLog>> _prev = {};
  List<WorkoutLog> _logs = [];
  StreamSubscription<List<WorkoutLog>>? _sub;

  int _ex = 0;
  _Phase _phase = _Phase.ready;
  int _reps = 8;
  final _started = DateTime.now();
  Timer? _clock;
  Duration _elapsed = Duration.zero;

  // مؤقت المجموعة/الراحة
  Timer? _timer;
  int _left = 0, _total = 0, _countdown = 0;

  String get _today => ymd(DateTime.now());
  Exercise _shownAt(int i) => _swapped[i] ?? _items[i].shown!;
  Exercise get _cur => _shownAt(_ex);
  Resolved get _r => _items[_ex];
  bool get _isRope => _cur.equipment == 'jump_rope';
  bool get _timed => _swapped.containsKey(_ex) ? _cur.timed : _r.timed;
  int _targetSets(int i) => setsForWeek(_items[i].pe.sets, widget.week, isRope: _shownAt(i).equipment == 'jump_rope');
  int get _targetSecs => _isRope ? ropeSecondsForWeek(widget.week) : _r.seconds;
  List<WorkoutLog> _logsFor(int i) => _logs.where((l) => l.exerciseId == _shownAt(i).id).toList();
  int get _doneSets => _logsFor(_ex).length;
  int get _totalSets => List.generate(_items.length, _targetSets).fold(0, (a, b) => a + b);
  int get _allDone => List.generate(_items.length, (i) => math.min(_logsFor(i).length, _targetSets(i))).fold(0, (a, b) => a + b);

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed = DateTime.now().difference(_started));
    });
    _init();
  }

  Future<void> _init() async {
    final s = await widget.db.sessionFor(_today, widget.day.id);
    for (var i = 0; i < _items.length; i++) {
      final e = _shownAt(i);
      _prev[e.id] = await widget.db.lastPerformance(e.id, _today);
    }
    _sub = widget.db.watchSessionLogs(s.id).listen((l) {
      if (mounted) setState(() => _logs = l);
    });
    if (!mounted) return;
    setState(() => _session = s);
    // ابدأ من أول حركة لم تكتمل
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final firstOpen = List.generate(_items.length, (i) => i).where((i) => _logsFor(i).length < _targetSets(i));
    if (firstOpen.isNotEmpty) _goTo(firstOpen.first, sound: false);
  }

  @override
  void dispose() {
    _clock?.cancel();
    _timer?.cancel();
    _sub?.cancel();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _suggestReps() {
    final prev = _prev[_cur.id] ?? [];
    final i = _doneSets;
    _reps = (i < prev.length ? prev[i].reps : null) ?? _r.repsMax;
  }

  void _goTo(int i, {bool sound = true}) {
    _timer?.cancel();
    setState(() {
      _ex = i;
      _phase = _Phase.ready;
      _suggestReps();
    });
    if (sound) Sound.play(Sfx.tap);
  }

  // ---------- المؤقتات ----------
  void _startCountdown() {
    Sound.haptic();
    setState(() {
      _phase = _Phase.countdown;
      _countdown = 3;
    });
    Sound.play(Sfx.tick);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_countdown > 1) {
        setState(() => _countdown--);
        Sound.play(Sfx.tick);
      } else {
        t.cancel();
        Sound.play(Sfx.go);
        _startWork();
      }
    });
  }

  void _startWork() {
    setState(() {
      _phase = _Phase.work;
      _left = _total = _targetSecs;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _left--);
      if (_left <= 3 && _left > 0) Sound.play(Sfx.tick);
      if (_left <= 0) {
        t.cancel();
        _completeSet(seconds: _total);
      }
    });
  }

  Future<void> _completeSet({int? reps, int? seconds}) async {
    if (_session == null) return;
    _timer?.cancel();
    Sound.play(Sfx.done);
    Sound.haptic(true);
    await widget.db.addLog(
      sessionId: _session!.id,
      date: _today,
      exerciseId: _cur.id,
      setNo: _doneSets + 1,
      reps: reps,
      seconds: seconds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    final finishedExercise = _logsFor(_ex).length >= _targetSets(_ex);
    final finishedAll = _allDone >= _totalSets;
    if (finishedAll) {
      _showSummary();
      return;
    }
    _startRest(_r.pe.restSec, thenNext: finishedExercise);
  }

  bool _restThenNext = false;
  void _startRest(int secs, {required bool thenNext}) {
    _restThenNext = thenNext;
    setState(() {
      _phase = _Phase.rest;
      _left = _total = secs;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _left--);
      if (_left <= 3 && _left > 0) Sound.play(Sfx.tick);
      if (_left <= 0) {
        t.cancel();
        Sound.play(Sfx.go);
        _endRest();
      }
    });
  }

  void _endRest() {
    _timer?.cancel();
    if (_restThenNext) {
      final next = List.generate(_items.length, (i) => i).where((i) => _logsFor(i).length < _targetSets(i));
      if (next.isNotEmpty) {
        _goTo(next.first, sound: false);
        return;
      }
    }
    setState(() {
      _phase = _Phase.ready;
      _suggestReps();
    });
  }

  // ---------- النهاية ----------
  Future<void> _showSummary() async {
    _timer?.cancel();
    Sound.play(Sfx.finish);
    final minutes = math.max(1, _elapsed.inMinutes);
    final totalReps = _logs.fold<int>(0, (a, l) => a + (l.reps ?? 0));
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => _SummarySheet(minutes: minutes, sets: _logs.length, reps: totalReps),
    );
    await widget.db.finishSession(_session!.id, durationMin: minutes, rpe: result);
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<bool> _confirmLeave() async {
    if (_logs.isEmpty) return true;
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تخرج من الجلسة؟'),
        content: const Text('كل المجموعات التي سجلتها محفوظة، وتقدر تكمل لاحقًا من نفس المكان.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'stay'), child: const Text('أكمل')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'finish'), child: const Text('أنهِ الجلسة')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'leave'), child: const Text('اخرج')),
        ],
      ),
    );
    if (r == 'finish') {
      _showSummary();
      return false;
    }
    return r == 'leave';
  }

  Future<void> _swap() async {
    final all = {for (final e in await widget.db.allExercises()) e.id: e};
    final ids = splitCsv(_items[_ex].original.alternatives).toList();
    final group = all.values.where((e) => e.muscleGroup == _items[_ex].original.muscleGroup && !ids.contains(e.id));
    final options = [
      _items[_ex].original,
      ...ids.map((i) => all[i]).whereType<Exercise>(),
      ...group,
    ].where((e) => e.id != _cur.id).toList();
    if (!mounted) return;
    final pick = await showModalBottomSheet<Exercise>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('بدّل لهذه الجلسة فقط', style: ctx.t.titleMedium),
            ),
            for (final e in options)
              ListTile(
                leading: ExerciseFigure(animKey: e.animKey, size: 44, playing: false),
                title: Text(e.name),
                subtitle: Text(e.muscleGroup),
                onTap: () => Navigator.pop(ctx, e),
              ),
          ],
        ),
      ),
    );
    if (pick == null) return;
    _prev[pick.id] = await widget.db.lastPerformance(pick.id, _today);
    setState(() {
      _swapped[_ex] = pick;
      _phase = _Phase.ready;
      _suggestReps();
    });
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (_session == null || _items.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: _items.isEmpty ? const Text('لا توجد حركات في هذه الجلسة.') : const CircularProgressIndicator(),
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Constrained(
            child: Column(children: [
              // ---- الشريط العلوي ----
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () async {
                      if (await _confirmLeave() && context.mounted) Navigator.of(context).pop();
                    },
                  ),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(widget.day.title, style: context.t.titleMedium),
                      Text('$_allDone من $_totalSets مجموعة', style: context.t.bodySmall),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: c.accentTint, borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      Icon(Icons.timer_outlined, size: 18, color: c.accent),
                      const SizedBox(width: 6),
                      Text(_fmt(_elapsed),
                          style: context.t.titleSmall?.copyWith(color: c.accent, fontFeatures: const [])),
                    ]),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: _totalSets == 0 ? 0 : _allDone / _totalSets),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 6),
                  ),
                ),
              ),
              // ---- شريط الحركات ----
              SizedBox(
                height: 44,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  itemCount: _items.length,
                  itemBuilder: (_, i) {
                    final done = _logsFor(i).length >= _targetSets(i);
                    final cur = i == _ex;
                    return GestureDetector(
                      onTap: () => _goTo(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsetsDirectional.only(end: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: cur ? c.accent : (done ? c.accentTint : c.card),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: cur ? c.accent : c.hairline),
                        ),
                        child: Row(children: [
                          if (done && !cur) Icon(Icons.check_rounded, size: 16, color: c.accent),
                          Text('${i + 1}',
                              style: context.t.labelMedium?.copyWith(color: cur ? c.canvas : c.ink)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
              // ---- الحركة الحالية ----
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 380),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(a),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(key: ValueKey('${_ex}_${_cur.id}'), child: _exercisePanel(context)),
                ),
              ),
              _controls(context),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _exercisePanel(BuildContext context) {
    final c = context.c;
    final prev = _prev[_cur.id] ?? [];
    final target = _timed
        ? '${_targetSets(_ex)} × $_targetSecs ث'
        : '${_targetSets(_ex)} × ${_r.repsMin == _r.repsMax ? _r.repsMin : '${_r.repsMin}–${_r.repsMax}'}';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      children: [
        if (_r.replaced || _swapped.containsKey(_ex))
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: c.peachTint, borderRadius: BorderRadius.circular(12)),
            child: Text(
              _swapped.containsKey(_ex) ? 'بدّلتها لهذه الجلسة بدل: ${_r.original.name}' : (_r.reason ?? ''),
              style: context.t.bodySmall?.copyWith(color: c.peachInk),
            ),
          ),
        Center(
          child: Container(
            decoration: BoxDecoration(color: c.card, shape: BoxShape.circle, border: Border.all(color: c.hairline)),
            padding: const EdgeInsets.all(14),
            child: ExerciseFigure(animKey: _cur.animKey, size: 190, playing: _phase != _Phase.rest),
          ),
        ),
        const SizedBox(height: 12),
        Text(_cur.name, textAlign: TextAlign.center, style: context.t.headlineSmall),
        const SizedBox(height: 4),
        Text('المجموعة ${math.min(_doneSets + 1, _targetSets(_ex))} من ${_targetSets(_ex)} · الهدف $target',
            textAlign: TextAlign.center, style: context.t.bodyMedium?.copyWith(color: c.inkMuted)),
        if (_r.pe.note.isNotEmpty)
          Text(_r.pe.note, textAlign: TextAlign.center, style: context.t.bodySmall),
        const SizedBox(height: 6),
        Dots(done: _doneSets, total: _targetSets(_ex), size: 12),
        const SizedBox(height: 6),
        if (prev.isNotEmpty)
          Text(
            'المرة السابقة: ${prev.map((l) => l.reps != null ? '${l.reps}' : '${l.seconds}ث').join('، ')}',
            textAlign: TextAlign.center,
            style: context.t.bodySmall,
          ),
        const SizedBox(height: 8),
        Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
          TextButton.icon(
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: const Text('الشرح'),
            onPressed: () => showExerciseSheet(context, widget.db, _cur),
          ),
          TextButton.icon(
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: const Text('بدّل الحركة'),
            onPressed: _swap,
          ),
        ]),
      ],
    );
  }

  Widget _controls(BuildContext context) {
    final c = context.c;
    Widget body;
    switch (_phase) {
      case _Phase.rest:
        body = Column(mainAxisSize: MainAxisSize.min, children: [
          TimerRing(
            left: _left,
            total: _total,
            label: _restThenNext ? 'راحة ثم الحركة التالية' : 'راحة',
            color: c.accent,
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() {
                  _left += 15;
                  _total += 15;
                }),
                child: const Text('+15 ث'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(onPressed: _endRest, child: const Text('تخطَّ الراحة')),
            ),
          ]),
        ]);
      case _Phase.countdown:
        body = SizedBox(
          height: 150,
          child: Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_countdown),
              tween: Tween(begin: 1.6, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutBack,
              builder: (_, s, child) => Transform.scale(scale: s, child: child),
              child: Text('$_countdown', style: context.t.displaySmall?.copyWith(fontSize: 72, color: c.accent)),
            ),
          ),
        );
      case _Phase.work:
        body = Column(mainAxisSize: MainAxisSize.min, children: [
          TimerRing(left: _left, total: _total, label: 'استمر', color: c.accent),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _completeSet(seconds: _total - _left),
              child: const Text('توقفت الآن، سجّل ما أنجزته'),
            ),
          ),
        ]);
      case _Phase.ready:
        body = _timed
            ? SizedBox(
                width: double.infinity,
                height: 60,
                child: FilledButton.icon(
                  icon: const Icon(Icons.play_arrow_rounded, size: 28),
                  label: Text('ابدأ $_targetSecs ثانية'),
                  onPressed: _startCountdown,
                ),
              )
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _roundBtn(Icons.remove_rounded, () => setState(() => _reps = math.max(0, _reps - 1))),
                  SizedBox(
                    width: 110,
                    child: Column(children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 150),
                        transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
                        child: Text('$_reps',
                            key: ValueKey(_reps), style: context.t.displaySmall?.copyWith(fontSize: 48)),
                      ),
                      Text('تكرار', style: context.t.bodySmall),
                    ]),
                  ),
                  _roundBtn(Icons.add_rounded, () => setState(() => _reps++)),
                ]),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('تمّت المجموعة'),
                    onPressed: () => _completeSet(reps: _reps),
                  ),
                ),
              ]);
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.hairline)),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        child: body,
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap) {
    final c = context.c;
    return Material(
      color: c.cardStrong,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          Sound.haptic();
          onTap();
        },
        child: SizedBox.square(dimension: 56, child: Icon(icon, color: c.ink)),
      ),
    );
  }
}

/// حلقة مؤقت دائرية مع رقم في الوسط.
class TimerRing extends StatelessWidget {
  final int left, total;
  final String label;
  final Color color;
  const TimerRing({super.key, required this.left, required this.total, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox.square(
      dimension: 150,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: total == 0 ? 0 : left / total),
        duration: const Duration(milliseconds: 900),
        builder: (_, v, __) => CustomPaint(
          painter: _RingPainter(v, color, c.cardStrong),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('${math.max(0, left)}', style: context.t.displaySmall?.copyWith(fontSize: 44)),
              Text(label, style: context.t.bodySmall),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final Color color, track;
  _RingPainter(this.v, this.color, this.track);
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 8;
    final center = size.center(Offset.zero);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    canvas.drawCircle(center, r, base);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -math.pi / 2,
      2 * math.pi * v.clamp(0, 1),
      false,
      base
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.v != v || old.color != color;
}

/// ملخص نهاية الجلسة مع احتفال صغير وتقييم الصعوبة.
class _SummarySheet extends StatefulWidget {
  final int minutes, sets, reps;
  const _SummarySheet({required this.minutes, required this.sets, required this.reps});
  @override
  State<_SummarySheet> createState() => _SummarySheetState();
}

class _SummarySheetState extends State<_SummarySheet> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
    ..forward();
  int? _rpe;

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            height: 120,
            child: AnimatedBuilder(
              animation: _a,
              builder: (_, __) => CustomPaint(
                size: const Size(double.infinity, 120),
                painter: _ConfettiPainter(_a.value, [c.accent, c.peachInk, c.butterInk, c.accentTint]),
                child: Center(
                  child: Transform.scale(
                    scale: Curves.elasticOut.transform(math.min(1, _a.value * 1.6)),
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                      child: Icon(Icons.emoji_events_rounded, color: c.canvas, size: 40),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Text('أحسنت! خلصت الجلسة', style: context.t.headlineSmall),
          const SizedBox(height: 12),
          Row(children: [
            StatTile(icon: Icons.timer_outlined, value: '${widget.minutes} د', label: 'المدة'),
            const SizedBox(width: 8),
            StatTile(icon: Icons.check_circle_outline, value: '${widget.sets}', label: 'مجموعة'),
            const SizedBox(width: 8),
            StatTile(icon: Icons.repeat_rounded, value: '${widget.reps}', label: 'تكرار'),
          ]),
          const SizedBox(height: 16),
          Text('كم كانت صعوبة الجلسة؟', style: context.t.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 1; i <= 10; i++)
                ChoiceChip(
                  showCheckmark: false,
                  label: Text('$i'),
                  selected: _rpe == i,
                  onSelected: (_) => setState(() => _rpe = i),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text('1 سهلة جدًا · 7 متعبة وبقي عندي طاقة · 10 أقصى جهد', style: context.t.bodySmall),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: () => Navigator.pop(context, _rpe), child: const Text('حفظ والعودة')),
          ),
        ]),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  _ConfettiPainter(this.t, this.colors);
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    final center = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 36; i++) {
      final ang = rnd.nextDouble() * math.pi * 2;
      final speed = 60 + rnd.nextDouble() * 110;
      final d = Curves.easeOutCubic.transform(t) * speed;
      final pos = center + Offset(math.cos(ang) * d, math.sin(ang) * d * 0.6 + t * t * 40);
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: (1 - t).clamp(0, 1));
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(ang + t * 6);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-3, -1.5, 6, 3), const Radius.circular(1)), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
