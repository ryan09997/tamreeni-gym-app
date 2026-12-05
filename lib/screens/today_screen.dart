import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../anim/media.dart';
import '../data/db.dart';
import '../data/seed.dart' show painRegionsAr;
import '../logic/calc.dart';
import '../logic/dates.dart';
import '../logic/pain.dart';
import '../logic/progress.dart';
import '../core/steps.dart';
import 'steps_sheet.dart';
import 'hiit_screen.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';
import '../widgets/pain_sheet.dart';
import '../widgets/rings.dart';
import 'plan_editor_screen.dart';
import 'session_screen.dart';
import 'warmup_screen.dart';

/// شاشة "تمرين اليوم": نظرة على جلسة اليوم وأزرار البدء.
/// التسجيل الفعلي صار في وضع الجلسة (SessionScreen).
class TodayScreen extends StatefulWidget {
  final AppDb db;
  const TodayScreen({super.key, required this.db});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  List<PlanDay> _days = [];
  String? _selectedId;
  List<(PlanExercise, Exercise)> _raw = [];
  Map<String, Exercise> _all = {};
  Set<String> _pain = {};
  final Map<String, List<WorkoutLog>> _previous = {};
  final Map<String, String> _hints = {};
  int? _todaySteps;
  int _proteinToday = 0, _proteinTarget = 150, _weekDone = 0;
  WorkoutSession? _session;
  int _week = 1;
  bool _loading = true;

  StreamSubscription? _daysSub, _painSub, _exSub;

  String get _today => ymd(DateTime.now());
  PlanDay? get _selected => _days.where((d) => d.id == _selectedId).firstOrNull;
  List<Resolved> get _items => resolveDay(_raw, _pain, _all);

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final p = await widget.db.profile();
    _week = planWeek(parseYmd(p.startDate), DateTime.now());
    _proteinTarget = proteinTargetForWeek(_week, p.goalProteinG);
    _all = {for (final e in await widget.db.allExercises()) e.id: e};
    _loadSteps();
    _painSub = widget.db.watchActivePain().listen((l) {
      if (mounted) setState(() => _pain = l.map((e) => e.region).toSet());
    });
    _daysSub = widget.db.watchPlanDays().listen((days) {
      _days = days;
      if (_selectedId == null || _selected == null) {
        _selectedId = days.where((d) => d.weekday == DateTime.now().weekday).firstOrNull?.id;
      }
      _watchDay();
    });
  }

  Future<void> _loadRings() async {
    final n = await widget.db.nutritionFor(_today);
    final now = DateTime.now();
    // بداية الأسبوع: الأحد
    final start = ymd(DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday % 7)));
    final done = (await widget.db.allSessions())
        .where((x) => x.date.compareTo(start) >= 0 && x.durationMin != null)
        .map((x) => x.date)
        .toSet()
        .length;
    if (mounted) {
      setState(() {
        _proteinToday = n?.proteinG ?? 0;
        _weekDone = done;
      });
    }
  }

  Future<void> _loadSteps() async {
    _loadRings();
    final synced = await StepsService.sync(widget.db, days: 3);
    final rows = await widget.db.watchStepsSince(_today).first;
    if (mounted) setState(() => _todaySteps = synced ?? rows.where((r) => r.date == _today).firstOrNull?.steps);
  }

  Future<void> _applyHint(PlanExercise pe, Exercise ex) async {
    final h = _hints[pe.id] ?? '';
    if (h.contains('الأصعب') && ex.harder.isNotEmpty) {
      await widget.db.updatePlanExercise(pe.id, PlanExercisesCompanion(exerciseId: Value(ex.harder)));
    } else if (pe.seconds != null) {
      await widget.db.updatePlanExercise(pe.id, PlanExercisesCompanion(seconds: Value(pe.seconds! + 10)));
    } else {
      await widget.db.updatePlanExercise(pe.id,
          PlanExercisesCompanion(repsMin: Value((pe.repsMin ?? 8) + 2), repsMax: Value((pe.repsMax ?? 12) + 2)));
    }
    if (mounted) toast(context, 'تم! هدفك الجديد في الخطة.');
  }

  void _watchDay() {
    _exSub?.cancel();
    final id = _selectedId;
    if (id == null) {
      _raw = [];
      _session = null;
      if (mounted) setState(() => _loading = false);
      return;
    }
    _exSub = widget.db.watchDayExercises(id).listen((items) async {
      _raw = items;
      _all = {for (final e in await widget.db.allExercises()) e.id: e};
      _session = await widget.db.existingSession(_today, id);
      _hints.clear();
      for (final (pe, ex) in items) {
        _previous[ex.id] ??= await widget.db.lastPerformance(ex.id, _today);
        final h = progressionHint(pe, ex, await widget.db.recentSessionsFor(ex.id));
        if (h != null) _hints[pe.id] = h;
      }
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  void dispose() {
    _daysSub?.cancel();
    _painSub?.cancel();
    _exSub?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    _previous.clear();
    _watchDay();
    await _loadSteps();
  }

  Future<void> _startWarmup() async {
    final go = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const WarmupScreen(), fullscreenDialog: true),
    );
    if (go == true && mounted) await _startSession();
  }

  Future<void> _startSession() async {
    final day = _selected;
    if (day == null) return;
    final items = _items;
    if (items.every((r) => r.skipped)) {
      return toast(context, 'كل حركات اليوم متوقفة بسبب الألم. جرّب المشي الخفيف أو استرح.');
    }
    await Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => SessionScreen(db: widget.db, day: day, items: items, week: _week),
    ));
    _refresh();
  }

  Future<void> _openEditor() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => PlanEditorScreen(db: widget.db, initialDayId: _selectedId)));
    _all = {for (final e in await widget.db.allExercises()) e.id: e};
    _refresh();
  }

  String _targetText(Resolved r) {
    final ex = r.shown ?? r.original;
    final sets = setsForWeek(r.pe.sets, _week, isRope: ex.equipment == 'jump_rope');
    if (r.timed) {
      final secs = ex.equipment == 'jump_rope' ? ropeSecondsForWeek(_week) : r.seconds;
      return '$sets × $secs ث';
    }
    final reps = r.repsMin == r.repsMax ? '${r.repsMin}' : '${r.repsMin}–${r.repsMax}';
    return '$sets × $reps';
  }

  String _prevText(List<WorkoutLog> logs) {
    if (logs.isEmpty) return 'أول مرة';
    final vals = logs.map((l) => l.reps != null ? '${l.reps}' : '${l.seconds}ث').join('، ');
    return 'آخر مرة: $vals';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final c = context.c;
    final todayName = weekdayNamesAr[DateTime.now().weekday]!;
    final day = _selected;
    final isRestDay = !_days.any((d) => d.weekday == DateTime.now().weekday);
    final cycleWeek = ((_week - 1) % 8) + 1;
    final items = _items;
    final replaced = items.where((r) => r.replaced || r.skipped).length;
    final done = _session?.durationMin != null;
    final minutes = 8 + items.where((r) => !r.skipped).length * 6;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ScreenHeader(
            kicker: '$todayName ${dayMonthAr(DateTime.now())}',
            title: 'تمرين اليوم',
            trailing: TextButton.icon(
              onPressed: () => showPainSheet(context, widget.db),
              icon: Icon(Icons.healing_outlined, size: 20, color: _pain.isEmpty ? c.inkMuted : c.peachInk),
              label: Text('عندي ألم', style: TextStyle(color: _pain.isEmpty ? c.inkMuted : c.peachInk)),
            ),
          ),
          // الحلقات: الخطوات والبروتين وجلسات الأسبوع
          SectionCard(
            onTap: () async {
              await showStepsSheet(context, widget.db, stepsTargetForWeek(_week));
              _loadSteps();
            },
            child: RingsCard(rings: [
              RingData(
                value: (_todaySteps ?? 0) / stepsTargetForWeek(_week),
                color: c.ringMove,
                icon: Icons.directions_walk_rounded,
                label: 'الخطوات',
                text: '${_todaySteps ?? 0} / ${stepsTargetForWeek(_week)}',
              ),
              RingData(
                value: _proteinToday / _proteinTarget,
                color: c.ringExercise,
                icon: Icons.egg_alt_rounded,
                label: 'البروتين',
                text: '$_proteinToday / $_proteinTarget غ',
              ),
              RingData(
                value: _days.isEmpty ? 0 : _weekDone / _days.length,
                color: c.ringStand,
                icon: Icons.fitness_center_rounded,
                label: 'تمارين الأسبوع',
                text: '$_weekDone / ${_days.length}',
              ),
            ]),
          ),
          // بطاقة التمرين الرئيسية
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: day == null
                      ? const [Color(0xFF3A3A3C), Color(0xFF1C1C1E)]
                      : const [Color(0xFF0A84FF), Color(0xFF5E2BFF)],
                ),
              ),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text('الأسبوع $cycleWeek من 8 · ${phaseLabel(_week)}',
                          maxLines: 2,
                          style: context.t.labelMedium?.copyWith(color: Colors.white.withValues(alpha: 0.8))),
                    ),
                    Icon(day == null ? Icons.self_improvement_rounded : Icons.fitness_center_rounded,
                        size: 28, color: Colors.white),
                  ]),
                  const SizedBox(height: 6),
                  Text(day?.title ?? (isRestDay ? 'يوم راحة' : 'اختر جلسة'),
                      style: context.t.displaySmall?.copyWith(color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                    day == null
                        ? 'مشي 30–40 دقيقة بوتيرة مريحة'
                        : '~$minutes دقيقة · ${items.length} حركات${done ? ' · أنجزتها اليوم ✓' : ''}',
                    style: context.t.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: List.generate(
                      8,
                      (i) => Expanded(
                        child: Container(
                          height: 6,
                          margin: const EdgeInsetsDirectional.only(end: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: i < cycleWeek ? 0.95 : 0.25),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (day != null) ...[
                    const SizedBox(height: 18),
                    BigButton(
                      label: done ? 'تمرّن مرة أخرى' : (_session != null ? 'أكمل التمرين' : 'ابدأ التمرين'),
                      icon: Icons.play_arrow_rounded,
                      color: Colors.white,
                      foreground: const Color(0xFF1D1D1F),
                      onPressed: _startSession,
                    ),
                    const SizedBox(height: 10),
                    BigButton(
                      label: 'إحماء موجّه أولًا · 5 دقائق',
                      icon: Icons.local_fire_department_rounded,
                      color: Colors.white.withValues(alpha: 0.18),
                      foreground: Colors.white,
                      onPressed: _startWarmup,
                    ),
                  ],
                ]),
              ),
            ),
          ),
          // اختيار اليوم
          SizedBox(
            height: 64,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: _days
                  .map((d) => Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          showCheckmark: false,
                          backgroundColor: context.c.card,
                          label: Text('${weekdayNamesAr[d.weekday]} · ${d.title}'),
                          selected: _selectedId == d.id,
                          onSelected: (_) {
                            setState(() => _selectedId = d.id);
                            _watchDay();
                          },
                        ),
                      ))
                  .toList(),
            ),
          ),
          if (_pain.isNotEmpty)
            SectionCard(
              tone: Tone.peach,
              title: 'وضع الألم مفعّل: ${_pain.map((r) => painRegionsAr[r] ?? r).join('، ')}',
              trailing: TextButton(onPressed: () => showPainSheet(context, widget.db), child: const Text('غيّر')),
              child: Text(replaced == 0
                  ? 'حركات هذا اليوم لا تضغط على هذه المنطقة. تمرّن بهدوء وتوقف عند أي ألم.'
                  : 'بدّلنا أو أوقفنا $replaced من حركات هذا اليوم حتى تتعافى. الخطة الأصلية لم تتغير.'),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Row(children: [
              Expanded(
                child: ActionTile(
                  icon: Icons.bolt_rounded,
                  title: 'مؤقت HIIT',
                  subtitle: 'تاباتا وفترات',
                  color: c.ringMove,
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => HiitScreen(db: widget.db))),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ActionTile(
                  icon: Icons.edit_calendar_rounded,
                  title: 'جدولي',
                  subtitle: 'عدّل أو أنشئ خطة',
                  color: const Color(0xFFFF9500),
                  onTap: _openEditor,
                ),
              ),
            ]),
          ),
          if (day == null)
            const SizedBox.shrink()
          else ...[
            GroupLabel('حركات الجلسة',
                trailing: TextButton(onPressed: _openEditor, child: const Text('تعديل'))),
            if (items.isEmpty)
              SectionCard(
                child: Text('لا حركات في هذا اليوم بعد. اضغط "عدّل الخطة" لإضافة حركات.',
                    style: TextStyle(color: c.inkMuted)),
              ),
            ...items.indexed.map((e) => _exerciseRow(e.$1 + 1, e.$2)),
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
    );
  }

  Widget _exerciseRow(int n, Resolved r) {
    final c = context.c;
    final ex = r.shown ?? r.original;
    final muted = r.skipped;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      decoration: BoxDecoration(
        color: r.replaced ? c.peachTint : c.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showExerciseSheet(context, widget.db, ex),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(children: [
              Opacity(
                opacity: muted ? 0.35 : 1,
                child: ExerciseThumb.of(ex, size: 72),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$n. ${ex.name}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.t.titleMedium?.copyWith(
                        color: muted ? c.inkMuted : null,
                        decoration: muted ? TextDecoration.lineThrough : null,
                      )),
                  const SizedBox(height: 2),
                  if (r.reason != null)
                    Text(r.replaced ? 'بدل "${r.original.name}" · ${r.reason}' : r.reason!,
                        style: context.t.bodySmall?.copyWith(color: c.peachInk))
                  else ...[
                    Text('${_targetText(r)} · راحة ${r.pe.restSec} ث',
                        style: context.t.bodyMedium?.copyWith(color: c.inkMuted)),
                    Text(_prevText(_previous[ex.id] ?? const []),
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.bodySmall),
                    if (_hints[r.pe.id] != null && !r.replaced)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: InkWell(
                          onTap: () => _applyHint(r.pe, ex),
                          child: Text('↑ جاهز تزيد: ${_hints[r.pe.id]} · اضغط للتطبيق',
                              style: context.t.labelSmall?.copyWith(color: c.accent)),
                        ),
                      ),
                  ],
                ]),
              ),
              Icon(Icons.chevron_left_rounded, color: c.inkMuted),
            ]),
          ),
        ),
      ),
    );
  }
}
