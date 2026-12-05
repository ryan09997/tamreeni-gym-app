// مؤقت HIIT وتاباتا: عمل/راحة/جولات بصوت، مع تدوير حركات HIIT وصورها.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../anim/media.dart';
import '../core/video.dart';
import '../core/sound.dart';
import '../data/db.dart';
import '../logic/dates.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';
import 'session_screen.dart' show TimerRing;

class _Preset {
  final String name;
  final int work, rest, rounds;
  const _Preset(this.name, this.work, this.rest, this.rounds);
}

const _presets = [
  _Preset('مبتدئ', 30, 30, 6),
  _Preset('تاباتا', 20, 10, 8),
  _Preset('HIIT', 40, 20, 8),
  _Preset('حرق طويل', 45, 15, 10),
];

enum _P { setup, countdown, work, rest, done }

class HiitScreen extends StatefulWidget {
  final AppDb db;
  const HiitScreen({super.key, required this.db});
  @override
  State<HiitScreen> createState() => _HiitScreenState();
}

class _HiitScreenState extends State<HiitScreen> {
  int _work = 30, _rest = 30, _rounds = 6;
  List<Exercise> _pool = [];
  final Set<String> _chosen = {};
  _P _p = _P.setup;
  int _round = 1, _left = 0;
  Timer? _t;
  final _start = DateTime.now();
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    widget.db.allExercises().then((all) {
      final pool = all.where((e) => e.category == 'hiit' || e.category == 'cardio').toList()
        ..sort((a, b) => a.level.compareTo(b.level));
      if (!mounted) return;
      setState(() {
        _pool = pool;
        _chosen.addAll(pool.where((e) => e.level == 'beginner').take(4).map((e) => e.id));
      });
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  List<Exercise> get _list => _pool.where((e) => _chosen.contains(e.id)).toList();
  Exercise? _exAt(int round) => _list.isEmpty ? null : _list[(round - 1) % _list.length];

  void _go() {
    WakelockPlus.enable().catchError((_) {});
    setState(() {
      _p = _P.countdown;
      _left = 3;
      _round = 1;
    });
    Sound.play(Sfx.tick);
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted || _paused) return;
    setState(() => _left--);
    if (_left > 0) {
      if (_left <= 3) Sound.play(Sfx.tick);
      return;
    }
    switch (_p) {
      case _P.countdown:
        _p = _P.work;
        _left = _work;
        Sound.play(Sfx.go);
        Sound.haptic(true);
      case _P.work:
        if (_round >= _rounds) {
          _finish();
          return;
        }
        _p = _P.rest;
        _left = _rest;
        Sound.play(Sfx.done);
      case _P.rest:
        _round++;
        _p = _P.work;
        _left = _work;
        Sound.play(Sfx.go);
        Sound.haptic(true);
      default:
        break;
    }
    setState(() {});
  }

  Future<void> _finish() async {
    _t?.cancel();
    Sound.play(Sfx.finish);
    setState(() => _p = _P.done);
    final mins = ((DateTime.now().difference(_start).inSeconds) / 60).ceil();
    final s = await widget.db.sessionFor(ymd(DateTime.now()), 'hiit');
    await widget.db.finishSession(s.id, durationMin: mins, notes: 'HIIT $_rounds×$_work/$_rest');
  }

  Widget _stepper(String label, int v, int step, int min, int max, ValueChanged<int> on) => Expanded(
        child: Column(children: [
          Text(label, style: context.t.bodySmall),
          FittedBox(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: v - step >= min ? () => on(v - step) : null,
                  icon: const Icon(Icons.remove_rounded)),
              Text('$v', style: context.t.titleLarge),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: v + step <= max ? () => on(v + step) : null,
                  icon: const Icon(Icons.add_rounded)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final total = _rounds * (_work + _rest) - _rest;
    return Scaffold(
      appBar: AppBar(title: const Text('مؤقت HIIT'), backgroundColor: c.canvas),
      body: SafeArea(child: Constrained(child: _p == _P.setup ? _setup(c, total) : _running(c))),
    );
  }

  Widget _setup(AppColors c, int total) => ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        SectionCard(
          title: 'اختر النظام',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in _presets)
              ChoiceChip(
                showCheckmark: false,
                label: Text('${p.name} · ${p.work}/${p.rest} × ${p.rounds}'),
                selected: _work == p.work && _rest == p.rest && _rounds == p.rounds,
                onSelected: (_) => setState(() {
                  _work = p.work;
                  _rest = p.rest;
                  _rounds = p.rounds;
                }),
              ),
          ]),
        ),
        SectionCard(
          title: 'أو عدّل بنفسك',
          child: Row(children: [
            _stepper('عمل (ث)', _work, 5, 10, 120, (v) => setState(() => _work = v)),
            _stepper('راحة (ث)', _rest, 5, 5, 120, (v) => setState(() => _rest = v)),
            _stepper('جولات', _rounds, 1, 1, 30, (v) => setState(() => _rounds = v)),
          ]),
        ),
        SectionCard(
          title: 'الحركات (تتبدّل كل جولة)',
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final e in _pool)
              FilterChip(
                label: Text(e.name),
                selected: _chosen.contains(e.id),
                onSelected: (v) => setState(() => v ? _chosen.add(e.id) : _chosen.remove(e.id)),
              ),
          ]),
        ),
        SectionCard(
          tone: Tone.butter,
          child: const Text('ابدأ بالمبتدئ. إذا قدرت تتكلم بصعوبة فهذا الجهد الصحيح. ألم صدر أو دوخة = توقف فورًا.'),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _go,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text('ابدأ · ${(total / 60).toStringAsFixed(1)} دقيقة'),
          ),
        ),
      ]);

  Widget _running(AppColors c) {
    final ex = _exAt(_round);
    final next = _exAt(_round + 1);
    final working = _p == _P.work;
    if (_p == _P.done) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('🔥', style: context.t.displayMedium),
            Text('خلصت $_rounds جولات!', style: context.t.headlineSmall),
            const SizedBox(height: 8),
            const Text('حُفظت في سجلّك وتحسب في السلسلة.'),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('رجوع')),
          ]),
        ),
      );
    }
    return Column(children: [
      const SizedBox(height: 8),
      Text('الجولة $_round من $_rounds', style: context.t.titleMedium),
      const SizedBox(height: 8),
      if (ex != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ExerciseMedia(
              imageKey: ex.imageKey, animKey: ex.animKey, height: 200, playing: working, onVideo: () => openExerciseVideo(ex)),
        ),
      const SizedBox(height: 8),
      Text(
          _p == _P.countdown
              ? 'استعد: ${ex?.name ?? ''}'
              : working
                  ? (ex?.name ?? 'شغل!')
                  : 'راحة · التالي: ${next?.name ?? ''}',
          textAlign: TextAlign.center,
          style: context.t.headlineSmall),
      const Spacer(),
      TimerRing(
        left: _left,
        total: _p == _P.countdown ? 3 : (working ? _work : _rest),
        label: _p == _P.countdown ? 'استعد' : (working ? 'شغل' : 'راحة'),
        color: working ? c.accent : c.peachInk,
      ),
      const Spacer(),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() => _paused = !_paused),
              child: Text(_paused ? 'كمّل' : 'إيقاف مؤقت'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton(
              onPressed: () {
                setState(() => _left = 1);
                _tick();
              },
              child: const Text('تخطَّ'),
            ),
          ),
        ]),
      ),
    ]);
  }
}
