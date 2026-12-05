// بطاقة التقدم: السلسلة، ملخص الأسبوع، والإنجازات.
import 'package:flutter/material.dart';

import '../data/db.dart';
import '../logic/calc.dart';
import '../logic/dates.dart';
import '../logic/progress.dart';
import '../ui/theme.dart';
import 'common.dart';

class ProgressCard extends StatefulWidget {
  final AppDb db;
  final List<BodyMeasurement> measurements;
  const ProgressCard({super.key, required this.db, required this.measurements});
  @override
  State<ProgressCard> createState() => _ProgressCardState();
}

class _Data {
  final int streak, weeks, weekSessions, weekSets, avgSteps, avgKcal, daysLogged;
  final List<Achievement> ach;
  const _Data(this.streak, this.weeks, this.weekSessions, this.weekSets, this.avgSteps, this.avgKcal, this.daysLogged,
      this.ach);
}

class _ProgressCardState extends State<ProgressCard> {
  _Data? _d;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ProgressCard old) {
    super.didUpdateWidget(old);
    if (old.measurements.length != widget.measurements.length) _load();
  }

  Future<void> _load() async {
    final db = widget.db;
    final now = DateTime.now();
    final p = await db.profile();
    final week = planWeek(parseYmd(p.startDate), now);
    final target = stepsTargetForWeek(week);
    final sessions = await db.allSessions();
    final steps = await db.watchStepsSince('2000-01-01').first;
    final ws = ymd(weekStartSunday(now));
    final weekSessions = sessions.where((s) => s.date.compareTo(ws) >= 0).toList();
    final weekSets = (await db.muscleSetsSince(ws)).values.fold(0, (a, b) => a + b);
    final weekSteps = steps.where((s) => s.date.compareTo(ws) >= 0).toList();
    final nut = await db.watchNutritionRange(ws, ymd(now)).first;
    final counts = <String, int>{};
    for (final s in sessions) {
      final w = ymd(weekStartSunday(parseYmd(s.date)));
      counts[w] = (counts[w] ?? 0) + 1;
    }
    final m = widget.measurements;
    final lost = m.isEmpty ? 0.0 : p.startWeightKg - m.last.weightKg;
    final streak = dayStreak(activeDays(sessions, steps, target), now);
    final ach = achievements(
      sessions: sessions.length,
      sets: await db.totalSets(),
      bestSteps: steps.isEmpty ? 0 : steps.map((s) => s.steps).reduce((a, b) => a > b ? a : b),
      dayStreakNow: streak,
      bestWeekSessions: counts.values.isEmpty ? 0 : counts.values.reduce((a, b) => a > b ? a : b),
      lostKg: lost,
    );
    if (!mounted) return;
    setState(() => _d = _Data(
          streak,
          weekStreak(sessions, now),
          weekSessions.length,
          weekSets,
          weekSteps.isEmpty ? 0 : weekSteps.map((s) => s.steps).reduce((a, b) => a + b) ~/ weekSteps.length,
          nut.isEmpty ? 0 : nut.map((n) => n.calories).reduce((a, b) => a + b) ~/ nut.length,
          nut.length,
          ach,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null) return const SizedBox(height: 8);
    final c = context.c;
    final done = d.ach.where((a) => a.done).length;
    return SectionCard(
      title: 'تقدّمي',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          StatTile(icon: Icons.local_fire_department_rounded, value: '${d.streak} يوم', label: 'سلسلة الحركة'),
          const SizedBox(width: 8),
          StatTile(icon: Icons.calendar_month_rounded, value: '${d.weeks} أسبوع', label: '3 جلسات أو أكثر'),
        ]),
        const SizedBox(height: 12),
        Text('هالأسبوع', style: context.t.titleSmall),
        const SizedBox(height: 4),
        Text(
          '${d.weekSessions} جلسات · ${d.weekSets} مجموعة'
          '${d.avgSteps > 0 ? ' · متوسط ${d.avgSteps} خطوة' : ''}'
          '${d.daysLogged > 0 ? ' · متوسط ${d.avgKcal} سعرة (${d.daysLogged} أيام)' : ''}',
          style: context.t.bodyMedium?.copyWith(color: c.inkMuted),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Text('الإنجازات · $done من ${d.ach.length}', style: context.t.titleSmall)),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: d.ach.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final a = d.ach[i];
              return Tooltip(
                message: a.desc,
                child: Container(
                  width: 88,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: a.done ? c.accentTint : c.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.hairline),
                  ),
                  child: Column(children: [
                    Opacity(opacity: a.done ? 1 : 0.35, child: Text(a.emoji, style: const TextStyle(fontSize: 26))),
                    Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.labelSmall),
                    const Spacer(),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                          value: a.progress, minHeight: 4, backgroundColor: c.cardStrong, color: c.accent),
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
