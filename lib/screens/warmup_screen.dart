// إحماء موجّه: كل خطوة برسمها ومؤقتها، وصوت انتقال خفيف.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../anim/figure.dart';
import '../core/sound.dart';
import '../data/seed.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';
import 'session_screen.dart' show TimerRing;

class WarmupScreen extends StatefulWidget {
  const WarmupScreen({super.key});
  @override
  State<WarmupScreen> createState() => _WarmupScreenState();
}

class _WarmupScreenState extends State<WarmupScreen> {
  int _i = 0;
  int _left = warmupSteps.first.seconds;
  bool _running = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    _t?.cancel();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _toggle() {
    if (_running) {
      _t?.cancel();
      setState(() => _running = false);
      return;
    }
    Sound.play(Sfx.go);
    setState(() => _running = true);
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _left--);
      if (_left <= 3 && _left > 0) Sound.play(Sfx.tick);
      if (_left <= 0) _next();
    });
  }

  void _next() {
    if (_i >= warmupSteps.length - 1) {
      _t?.cancel();
      Sound.play(Sfx.finish);
      setState(() {
        _running = false;
        _i = warmupSteps.length;
      });
      return;
    }
    Sound.play(Sfx.done);
    setState(() {
      _i++;
      _left = warmupSteps[_i].seconds;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final done = _i >= warmupSteps.length;
    final step = done ? null : warmupSteps[_i];
    final totalSec = warmupSteps.fold<int>(0, (a, s) => a + s.seconds);
    return Scaffold(
      appBar: AppBar(title: const Text('الإحماء'), backgroundColor: c.canvas),
      body: SafeArea(
        child: Constrained(
          child: done
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.local_fire_department_rounded, size: 72, color: c.accent),
                    const SizedBox(height: 12),
                    Text('جسمك جاهز!', style: context.t.headlineSmall),
                    const SizedBox(height: 20),
                    FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ابدأ التمرين')),
                  ]),
                )
              : Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: Row(children: [
                      Text('الخطوة ${_i + 1} من ${warmupSteps.length}', style: context.t.bodySmall),
                      const Spacer(),
                      Text('~${(totalSec / 60).round()} دقائق', style: context.t.bodySmall),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Dots(done: _i, total: warmupSteps.length, size: 12),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      child: Column(
                        key: ValueKey(_i),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: c.card, shape: BoxShape.circle, border: Border.all(color: c.hairline)),
                            child: ExerciseFigure(animKey: step!.anim, size: 200),
                          ),
                          const SizedBox(height: 16),
                          Text(step.title, style: context.t.headlineSmall),
                          const SizedBox(height: 4),
                          Text(step.hint, style: context.t.bodyMedium?.copyWith(color: c.inkMuted)),
                        ],
                      ),
                    ),
                  ),
                  TimerRing(left: _left, total: step.seconds, label: 'ثانية', color: c.accent),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(children: [
                      Expanded(
                        child: OutlinedButton(onPressed: _next, child: const Text('التالي')),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          icon: Icon(_running ? Icons.pause_rounded : Icons.play_arrow_rounded),
                          label: Text(_running ? 'إيقاف مؤقت' : 'ابدأ'),
                          onPressed: _toggle,
                        ),
                      ),
                    ]),
                  ),
                ]),
        ),
      ),
    );
  }
}
