// تعديل الخطة من داخل التطبيق: الأيام والحركات والترتيب والأهداف، وإعادة الأصل.
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../anim/media.dart';
import '../data/db.dart';
import '../data/templates.dart';
import '../logic/dates.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';
import 'exercises_screen.dart' show pickExercise;

class PlanEditorScreen extends StatefulWidget {
  final AppDb db;
  final String? initialDayId;
  const PlanEditorScreen({super.key, required this.db, this.initialDayId});
  @override
  State<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

class _PlanEditorScreenState extends State<PlanEditorScreen> {
  String? _dayId;

  @override
  void initState() {
    super.initState();
    _dayId = widget.initialDayId;
  }

  Future<void> _editDay(PlanDay d) async {
    final title = TextEditingController(text: d.title);
    var weekday = d.weekday;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('تعديل اليوم'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'اسم الجلسة')),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: weekday,
              decoration: const InputDecoration(labelText: 'اليوم'),
              items: [
                for (final w in [7, 1, 2, 3, 4, 5, 6]) DropdownMenuItem(value: w, child: Text(weekdayNamesAr[w]!)),
              ],
              onChanged: (v) => set(() => weekday = v ?? weekday),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok == true) {
      await widget.db.updatePlanDay(d.id, PlanDaysCompanion(title: Value(title.text.trim()), weekday: Value(weekday)));
    }
  }

  Future<void> _addDay(List<PlanDay> days) async {
    final used = days.map((d) => d.weekday).toSet();
    final free = [7, 1, 2, 3, 4, 5, 6].where((w) => !used.contains(w)).toList();
    if (free.isEmpty) return toast(context, 'كل أيام الأسبوع فيها جلسات');
    final id = await widget.db.addPlanDay(free.first, 'جلسة جديدة');
    setState(() => _dayId = id);
  }

  Future<void> _editTargets(PlanExercise pe, Exercise ex) async {
    final timed = pe.seconds != null;
    final sets = TextEditingController(text: '${pe.sets}');
    final a = TextEditingController(text: '${timed ? pe.seconds : pe.repsMin ?? 8}');
    final b = TextEditingController(text: '${pe.repsMax ?? 12}');
    final rest = TextEditingController(text: '${pe.restSec}');
    final note = TextEditingController(text: pe.note);
    var isTimed = timed;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(ex.name),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('تكرارات')),
                  ButtonSegment(value: true, label: Text('ثوانٍ')),
                ],
                selected: {isTimed},
                onSelectionChanged: (s) => set(() => isTimed = s.first),
              ),
              const SizedBox(height: 12),
              _num(sets, 'عدد المجموعات'),
              if (isTimed)
                _num(a, 'الثواني')
              else
                Row(children: [
                  Expanded(child: _num(a, 'أقل تكرار')),
                  const SizedBox(width: 8),
                  Expanded(child: _num(b, 'أعلى تكرار')),
                ]),
              _num(rest, 'الراحة (ثانية)'),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'ملاحظة (مثل: لكل رجل)')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    int? n(TextEditingController c) => int.tryParse(c.text.trim());
    await widget.db.updatePlanExercise(
      pe.id,
      PlanExercisesCompanion(
        sets: Value((n(sets) ?? pe.sets).clamp(1, 12)),
        seconds: Value(isTimed ? (n(a) ?? 30) : null),
        repsMin: Value(isTimed ? null : (n(a) ?? 8)),
        repsMax: Value(isTimed ? null : (n(b) ?? n(a) ?? 12)),
        restSec: Value((n(rest) ?? pe.restSec).clamp(0, 600)),
        note: Value(note.text.trim()),
      ),
    );
  }

  Future<void> _plansSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StreamBuilder<List<Plan>>(
        stream: widget.db.watchPlans(),
        builder: (ctx, snap) {
          final plans = snap.data ?? [];
          return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            Text('جداولي', style: ctx.t.titleLarge),
            const SizedBox(height: 4),
            Text('الجدول المفعّل هو اللي يظهر في "تمرين اليوم". سجلّك يبقى مهما بدّلت.', style: ctx.t.bodySmall),
            const SizedBox(height: 8),
            for (final p in plans)
              Card(
                elevation: 0,
                color: p.isActive ? ctx.c.accentTint : ctx.c.card,
                child: ListTile(
                  leading: Icon(p.isActive ? Icons.radio_button_checked : Icons.radio_button_off, color: ctx.c.accent),
                  title: Text(p.name),
                  subtitle: Text(p.isActive ? 'مفعّل الآن' : 'اضغط للتفعيل'),
                  onTap: () async {
                    await widget.db.setActivePlan(p.id);
                    if (mounted) setState(() => _dayId = null);
                  },
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'rename') {
                        final t = TextEditingController(text: p.name);
                        final name = await showDialog<String>(
                          context: ctx,
                          builder: (d) => AlertDialog(
                            title: const Text('اسم الجدول'),
                            content: TextField(controller: t, autofocus: true),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
                              FilledButton(onPressed: () => Navigator.pop(d, t.text.trim()), child: const Text('حفظ')),
                            ],
                          ),
                        );
                        if (name != null && name.isNotEmpty) await widget.db.renamePlan(p.id, name);
                      } else if (v == 'copy') {
                        await widget.db.createPlan('${p.name} (نسخة)', copyFrom: p.id);
                        if (mounted) setState(() => _dayId = null);
                      } else if (v == 'delete') {
                        await widget.db.deletePlan(p.id);
                        if (mounted) setState(() => _dayId = null);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'rename', child: Text('غيّر الاسم')),
                      const PopupMenuItem(value: 'copy', child: Text('انسخه لجدول جديد')),
                      if (p.id != 'plan_home_v1') const PopupMenuItem(value: 'delete', child: Text('احذف')),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Text('جدول جديد من قالب', style: ctx.t.titleMedium),
            const SizedBox(height: 6),
            for (final t in planTemplates)
              Card(
                elevation: 0,
                color: ctx.c.card,
                child: ListTile(
                  leading: Icon(t.id == 'blank' ? Icons.add_box_outlined : Icons.auto_awesome_outlined, color: ctx.c.accent),
                  title: Text(t.name),
                  subtitle: Text(t.desc),
                  onTap: () async {
                    await widget.db.createPlan(t.name, template: t.id == 'blank' ? null : t);
                    if (mounted) setState(() => _dayId = null);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) toast(context, 'أنشأنا "${t.name}" وفعّلناه. عدّله كما تحب.');
                  },
                ),
              ),
          ]);
        },
      ),
    );
  }

  Future<void> _variant(PlanExercise pe, Exercise ex, bool harder) async {
    final id = harder ? ex.harder : ex.easier;
    if (id.isEmpty) return toast(context, harder ? 'لا توجد نسخة أصعب مسجلة لهذه الحركة' : 'لا توجد نسخة أسهل مسجلة لهذه الحركة');
    final other = await widget.db.exerciseById(id);
    if (other == null) return;
    await widget.db.updatePlanExercise(
      pe.id,
      PlanExercisesCompanion(
        exerciseId: Value(other.id),
        seconds: Value(other.timed ? (pe.seconds ?? 30) : null),
        repsMin: Value(other.timed ? null : (pe.repsMin ?? 8)),
        repsMax: Value(other.timed ? null : (pe.repsMax ?? 12)),
      ),
    );
    if (mounted) toast(context, 'صارت: ${other.name}');
  }

  Widget _num(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(controller: c, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: label)),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<List<Plan>>(
          stream: widget.db.watchPlans(),
          builder: (context, snap) {
            final active = (snap.data ?? []).where((p) => p.isActive).firstOrNull;
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _plansSheet,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('تعديل الجدول', style: context.t.bodySmall),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: Text(active?.name ?? '', overflow: TextOverflow.ellipsis, style: context.t.titleMedium)),
                    const Icon(Icons.expand_more_rounded),
                  ]),
                ]),
              ),
            );
          },
        ),
        backgroundColor: c.canvas,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'plans') return _plansSheet();
              if (v == 'reset') {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('ترجع الخطة الأصلية؟'),
                    content: const Text('ترجع الأيام والحركات كما كانت في خطة 8 أسابيع. سجلّ تمارينك لا يتأثر.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('رجّعها')),
                    ],
                  ),
                );
                if (ok == true) {
                  await widget.db.resetPlan();
                  if (context.mounted) toast(context, 'رجعت الخطة الأصلية');
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'plans', child: Text('جداولي وقوالب جاهزة')),
              PopupMenuItem(value: 'reset', child: Text('إعادة الخطة الأصلية')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Constrained(
          child: StreamBuilder<List<PlanDay>>(
            stream: widget.db.watchPlanDays(),
            builder: (context, snap) {
              final days = snap.data ?? [];
              if (days.isNotEmpty && (_dayId == null || !days.any((d) => d.id == _dayId))) {
                _dayId = days.first.id;
              }
              final day = days.where((d) => d.id == _dayId).firstOrNull;
              return Column(children: [
                SizedBox(
                  height: 54,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    children: [
                      for (final d in days)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            showCheckmark: false,
                            label: Text('${weekdayNamesAr[d.weekday]} · ${d.title}'),
                            selected: d.id == _dayId,
                            onSelected: (_) => setState(() => _dayId = d.id),
                          ),
                        ),
                      ActionChip(
                        avatar: Icon(Icons.add_rounded, size: 18, color: c.accent),
                        label: const Text('يوم'),
                        onPressed: () => _addDay(days),
                      ),
                    ],
                  ),
                ),
                if (day != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
                    child: Row(children: [
                      Expanded(
                        child: Text('${weekdayNamesAr[day.weekday]} · ${day.title}', style: context.t.titleMedium),
                      ),
                      IconButton(
                          tooltip: 'تعديل الاسم واليوم',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _editDay(day)),
                      IconButton(
                        tooltip: 'حذف اليوم',
                        icon: Icon(Icons.delete_outline, color: c.danger),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text('تحذف ${day.title}؟'),
                              content: const Text('تقدر ترجعه لاحقًا من "إعادة الخطة الأصلية".'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('احذف')),
                              ],
                            ),
                          );
                          if (ok == true) await widget.db.deletePlanDay(day.id);
                        },
                      ),
                    ]),
                  ),
                if (day != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.south_rounded, size: 18),
                          label: const Text('اليوم أسهل'),
                          onPressed: () async {
                            await widget.db.adjustDayIntensity(day.id, -1);
                            if (context.mounted) toast(context, 'خففنا اليوم: مجموعة أقل وراحة أطول');
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.north_rounded, size: 18),
                          label: const Text('اليوم أصعب'),
                          onPressed: () async {
                            await widget.db.adjustDayIntensity(day.id, 1);
                            if (context.mounted) toast(context, 'زدنا الشدة: مجموعة أكثر وراحة أقصر');
                          },
                        ),
                      ),
                    ]),
                  ),
                if (days.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('هذا الجدول فاضي. اضغط "+ يوم" فوق لإضافة أول جلسة.',
                        textAlign: TextAlign.center, style: context.t.bodyMedium),
                  ),
                if (day != null)
                  Expanded(
                    child: StreamBuilder<List<(PlanExercise, Exercise)>>(
                      stream: widget.db.watchDayExercises(day.id),
                      builder: (context, s2) {
                        final items = s2.data ?? [];
                        return ReorderableListView.builder(
                          buildDefaultDragHandles: false,
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                          itemCount: items.length,
                          onReorder: (a, b) {
                            final ids = items.map((e) => e.$1.id).toList();
                            if (b > a) b--;
                            ids.insert(b, ids.removeAt(a));
                            widget.db.reorderPlanExercises(ids);
                          },
                          itemBuilder: (context, i) {
                            final (pe, ex) = items[i];
                            final target = pe.seconds != null
                                ? '${pe.sets} × ${pe.seconds} ث'
                                : '${pe.sets} × ${pe.repsMin == pe.repsMax ? pe.repsMin : '${pe.repsMin}–${pe.repsMax}'}';
                            return Container(
                              key: ValueKey(pe.id),
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: c.card,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: c.hairline),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsetsDirectional.only(start: 8, end: 4),
                                leading: ExerciseThumb(imageKey: ex.imageKey, animKey: ex.animKey, size: 48),
                                title: Text(ex.name, style: context.t.titleSmall),
                                subtitle: Text('$target · راحة ${pe.restSec} ث'),
                                onTap: () => _editTargets(pe, ex),
                                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                  PopupMenuButton<String>(
                                    tooltip: 'خيارات',
                                    onSelected: (v) async {
                                      if (v == 'swap') {
                                        final pick = await pickExercise(context, widget.db, title: 'بدّل ${ex.name} بـ');
                                        if (pick != null) {
                                          await widget.db.updatePlanExercise(
                                              pe.id,
                                              PlanExercisesCompanion(
                                                exerciseId: Value(pick.id),
                                                seconds: Value(pick.timed ? (pe.seconds ?? 30) : null),
                                                repsMin: Value(pick.timed ? null : (pe.repsMin ?? 8)),
                                                repsMax: Value(pick.timed ? null : (pe.repsMax ?? 12)),
                                              ));
                                        }
                                      } else if (v == 'easier') {
                                        await _variant(pe, ex, false);
                                      } else if (v == 'harder') {
                                        await _variant(pe, ex, true);
                                      } else if (v == 'info') {
                                        showExerciseSheet(context, widget.db, ex);
                                      } else if (v == 'delete') {
                                        await widget.db.removePlanExercise(pe.id);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      const PopupMenuItem(value: 'swap', child: Text('بدّل بحركة أخرى')),
                                      if (ex.easier.isNotEmpty) const PopupMenuItem(value: 'easier', child: Text('نسخة أسهل')),
                                      if (ex.harder.isNotEmpty) const PopupMenuItem(value: 'harder', child: Text('نسخة أصعب')),
                                      const PopupMenuItem(value: 'info', child: Text('الشرح')),
                                      const PopupMenuItem(value: 'delete', child: Text('احذف من اليوم')),
                                    ],
                                  ),
                                  ReorderableDragStartListener(
                                    index: i,
                                    child: Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Icon(Icons.drag_indicator_rounded, color: c.inkMuted),
                                    ),
                                  ),
                                ]),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ]);
            },
          ),
        ),
      ),
      floatingActionButton: _dayId == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: c.accent,
              foregroundColor: c.canvas,
              elevation: 0,
              focusElevation: 0,
              hoverElevation: 0,
              highlightElevation: 0,
              icon: const Icon(Icons.add_rounded),
              label: const Text('أضف حركة'),
              onPressed: () async {
                final pick = await pickExercise(context, widget.db, title: 'أضف حركة');
                if (pick != null) await widget.db.addPlanExercise(_dayId!, pick.id, timed: pick.timed);
              },
            ),
    );
  }
}
