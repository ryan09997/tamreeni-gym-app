import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/db.dart';
import '../logic/calc.dart';
import '../logic/dates.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';

class TodayScreen extends StatefulWidget {
  final AppDb db;
  const TodayScreen({super.key, required this.db});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  List<PlanDay> _days = [];
  PlanDay? _selected;
  List<(PlanExercise, Exercise)> _items = [];
  WorkoutSession? _session;
  Stream<List<WorkoutLog>>? _logs;
  final Map<String, List<WorkoutLog>> _previous = {};
  int _week = 1;
  bool _loading = true;

  // مؤقت الراحة
  Timer? _timer;
  int _restLeft = 0;
  int _restTotal = 0;

  String get _today => ymd(DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await widget.db.profile();
    _week = planWeek(parseYmd(p.startDate), DateTime.now());
    _days = await widget.db.activePlanDays();
    final todayW = DateTime.now().weekday;
    _selected ??= _days.where((d) => d.weekday == todayW).firstOrNull;
    await _loadDay();
  }

  Future<void> _loadDay() async {
    _items = _selected == null ? [] : await widget.db.dayExercises(_selected!.id);
    _session = null;
    _logs = null;
    if (_selected != null) {
      final existing = await widget.db.existingSession(_today, _selected!.id);
      _session = existing;
      _logs = existing == null ? null : widget.db.watchSessionLogs(existing.id);
    }
    _previous.clear();
    for (final (_, ex) in _items) {
      _previous[ex.id] = await widget.db.lastPerformance(ex.id, _today);
    }
    if (mounted) setState(() => _loading = false);
  }

  void _startRest(int seconds) {
    _timer?.cancel();
    setState(() => _restLeft = _restTotal = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _restLeft--);
      if (_restLeft <= 0) {
        t.cancel();
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      }
    });
  }

  int _targetSets(PlanExercise pe, Exercise ex) =>
      setsForWeek(pe.sets, _week, isRope: ex.equipment == 'jump_rope');

  String _targetText(PlanExercise pe, Exercise ex) {
    final sets = _targetSets(pe, ex);
    if (pe.seconds != null) {
      final secs = ex.equipment == 'jump_rope' ? ropeSecondsForWeek(_week) : pe.seconds!;
      return '$sets × $secs ث';
    }
    final reps = pe.repsMin == pe.repsMax ? '${pe.repsMin}' : '${pe.repsMin}–${pe.repsMax}';
    return '$sets × $reps';
  }

  String _prevText(List<WorkoutLog> logs) {
    if (logs.isEmpty) return 'لا يوجد أداء سابق';
    final vals = logs.map((l) => l.reps != null ? '${l.reps}' : '${l.seconds}ث').join('، ');
    return 'المرة السابقة (${dayMonthAr(parseYmd(logs.first.date))}): $vals';
  }

  Future<void> _logSet(PlanExercise pe, Exercise ex, List<WorkoutLog> done) async {
    final isTime = pe.seconds != null;
    final prev = _previous[ex.id] ?? [];
    final idx = done.length;
    final suggestion = isTime
        ? (ex.equipment == 'jump_rope' ? ropeSecondsForWeek(_week) : (idx < prev.length ? prev[idx].seconds : pe.seconds))
        : (idx < prev.length ? prev[idx].reps : pe.repsMax);
    final v = await askInt(context, isTime ? 'كم ثانية؟ (المجموعة ${idx + 1})' : 'كم تكرارًا؟ (المجموعة ${idx + 1})',
        initial: suggestion, suffix: isTime ? 'ث' : 'تكرار');
    if (v == null) return;
    if (_session == null) {
      _session = await widget.db.sessionFor(_today, _selected!.id);
      _logs = widget.db.watchSessionLogs(_session!.id);
    }
    await widget.db.addLog(
      sessionId: _session!.id,
      date: _today,
      exerciseId: ex.id,
      setNo: idx + 1,
      reps: isTime ? null : v,
      seconds: isTime ? v : null,
    );
    setState(() {});
    _startRest(pe.restSec);
  }

  Future<void> _editTargets(PlanExercise pe) async {
    final sets = await askInt(context, 'عدد المجموعات الأساسي', initial: pe.sets);
    if (sets == null || !mounted) return;
    int? rMin = pe.repsMin, rMax = pe.repsMax, secs = pe.seconds;
    if (pe.seconds != null) {
      secs = await askInt(context, 'الثواني', initial: pe.seconds) ?? secs;
    } else {
      rMin = await askInt(context, 'أقل تكرار', initial: pe.repsMin) ?? rMin;
      if (!mounted) return;
      rMax = await askInt(context, 'أعلى تكرار', initial: pe.repsMax) ?? rMax;
    }
    if (!mounted) return;
    final rest = await askInt(context, 'الراحة بالثواني', initial: pe.restSec) ?? pe.restSec;
    await widget.db.updatePlanExercise(
        pe.id,
        PlanExercisesCompanion(
            sets: Value(sets), repsMin: Value(rMin), repsMax: Value(rMax), seconds: Value(secs), restSec: Value(rest)));
    await _loadDay();
  }

  Future<void> _finish() async {
    if (_session == null) return toast(context, 'سجّل مجموعة واحدة على الأقل أولًا');
    final rpe = await askInt(context, 'كم كانت صعوبة الجلسة من 10؟', initial: 7);
    if (!mounted) return;
    final mins = await askInt(context, 'مدة الجلسة بالدقائق', initial: 40, suffix: 'د');
    await widget.db.finishSession(_session!.id, durationMin: mins, rpe: rpe?.clamp(1, 10));
    if (mounted) toast(context, 'أحسنت! حُفظت الجلسة');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final c = context.c;
    final todayName = weekdayNamesAr[DateTime.now().weekday]!;
    final isRestDay = !_days.any((d) => d.weekday == DateTime.now().weekday);
    final cycleWeek = ((_week - 1) % 8) + 1;
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 110),
            children: [
              ScreenHeader(kicker: '$todayName ${dayMonthAr(DateTime.now())}', title: 'تمرين اليوم'),
              SectionCard(
                tone: Tone.accent,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: BigNumber(
                        label: 'الأسبوع $cycleWeek من 8',
                        value: _selected?.title ?? (isRestDay ? 'يوم راحة' : 'اختر جلسة'),
                        color: c.ink,
                      ),
                    ),
                    Icon(_selected == null ? Icons.self_improvement : Icons.fitness_center, size: 36, color: c.accent),
                  ]),
                  const SizedBox(height: 6),
                  Text(phaseLabel(_week), style: context.t.bodyMedium?.copyWith(color: c.inkMuted)),
                  const SizedBox(height: 12),
                  Dots(done: cycleWeek, total: 8, size: 12),
                  const SizedBox(height: 14),
                  Row(children: [
                    StatTile(icon: Icons.directions_walk, value: '${stepsTargetForWeek(_week)}', label: 'خطوة يوميًا'),
                    const SizedBox(width: 8),
                    StatTile(
                        icon: Icons.format_list_numbered,
                        value: _selected == null ? 'مشي' : '${_items.length} حركات',
                        label: _selected == null ? '30–40 دقيقة' : '~40 دقيقة'),
                  ]),
                ]),
              ),
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  children: _days
                      .map((d) => Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text('${weekdayNamesAr[d.weekday]} · ${d.title}'),
                              selected: _selected?.id == d.id,
                              onSelected: (_) {
                                setState(() => _selected = d);
                                _loadDay();
                              },
                            ),
                          ))
                      .toList(),
                ),
              ),
              if (_selected == null)
                const SectionCard(
                  title: 'خذها بهدوء اليوم',
                  child: Text('مشي 30–40 دقيقة بوتيرة مريحة، أو راحة تامة. وإن أردت التمرين اليوم فاختر جلسة من الأعلى.'),
                )
              else ...[
                const FoldCard(
                  title: 'الإحماء · 5 دقائق',
                  icon: Icons.local_fire_department_outlined,
                  child: Text('تدوير المفاصل، ثم 20 سكوات خفيف، ثم 10 بوش أب على الجدار، ثم دقيقة مشي أو قفز خفيف في المكان.\n'
                      'في كل مجموعة توقف وقد بقي لديك 2–3 تكرارات.'),
                ),
                ..._items.indexed.map((e) => _exerciseCard(e.$1 + 1, e.$2.$1, e.$2.$2)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: FilledButton.icon(
                    onPressed: _finish,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('إنهاء الجلسة'),
                  ),
                ),
              ],
              const FoldCard(
                title: 'متى أتوقف فورًا؟',
                icon: Icons.health_and_safety_outlined,
                tone: Tone.butter,
                child: Text('عند ألم أو ضيق في الصدر، أو دوخة شديدة، أو ضيق نفس غير طبيعي، أو ألم حاد في مفصل.\n'
                    'ألم الركبة أو الكعب مع الحبل يعني الانتقال للمشي فورًا.'),
              ),
            ],
          ),
        ),
        if (_restLeft > 0)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
              decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                Icon(Icons.timer_outlined, color: c.canvas),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('راحة · $_restLeft ث', style: context.t.titleSmall?.copyWith(color: c.canvas)),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _restTotal == 0 ? 0 : _restLeft / _restTotal,
                        minHeight: 4,
                        backgroundColor: c.canvas.withValues(alpha: 0.2),
                        color: c.accentTint,
                      ),
                    ),
                  ]),
                ),
                TextButton(
                  onPressed: () {
                    _timer?.cancel();
                    setState(() => _restLeft = 0);
                  },
                  child: Text('تخطَّ', style: TextStyle(color: c.accentTint)),
                ),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _exerciseCard(int n, PlanExercise pe, Exercise ex) {
    final target = _targetSets(pe, ex);
    final c = context.c;
    return StreamBuilder<List<WorkoutLog>>(
      stream: _logs ?? Stream.value(const <WorkoutLog>[]),
      builder: (context, snap) {
        final done = (snap.data ?? []).where((l) => l.exerciseId == ex.id).toList();
        final complete = done.length >= target;
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 14),
          decoration: BoxDecoration(
            color: complete ? c.accentTint : c.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: complete ? c.accentTint : c.hairline),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: complete ? c.accent : c.cardStrong,
                ),
                child: complete
                    ? Icon(Icons.check_rounded, size: 18, color: c.canvas)
                    : Text('$n', style: context.t.labelMedium),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => showExerciseSheet(context, widget.db, ex),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ex.name, style: context.t.titleMedium),
                    const SizedBox(height: 2),
                    Text('${_targetText(pe, ex)}${pe.note.isNotEmpty ? ' · ${pe.note}' : ''} · راحة ${pe.restSec} ث',
                        style: context.t.bodyMedium?.copyWith(color: c.inkMuted)),
                    Text(_prevText(_previous[ex.id] ?? []), style: context.t.bodySmall),
                  ]),
                ),
              ),
              IconButton(
                tooltip: 'عدّل الهدف',
                icon: Icon(Icons.tune_rounded, color: c.inkMuted, size: 20),
                onPressed: () => _editTargets(pe),
              ),
            ]),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 42, end: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ...done.map((l) => InputChip(
                        label: Text(l.reps != null ? '${l.reps}' : '${l.seconds} ث'),
                        selected: true,
                        showCheckmark: false,
                        deleteIconColor: c.inkMuted,
                        onDeleted: () => widget.db.softDeleteLog(l.id).then((_) => setState(() {})),
                      )),
                  if (!complete || done.isEmpty)
                    ActionChip(
                      avatar: Icon(Icons.add_rounded, color: c.accent, size: 18),
                      label: Text('مجموعة ${done.length + 1} من $target'),
                      onPressed: () => _logSet(pe, ex, done),
                    )
                  else
                    ActionChip(
                      avatar: Icon(Icons.add_rounded, color: c.inkMuted, size: 18),
                      label: const Text('إضافية'),
                      onPressed: () => _logSet(pe, ex, done),
                    ),
                ],
              ),
            ),
          ]),
        );
      },
    );
  }
}
