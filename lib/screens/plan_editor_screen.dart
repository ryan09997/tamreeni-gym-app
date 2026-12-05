// تعديل الخطة من داخل التطبيق: الأيام والحركات والترتيب والأهداف، وإعادة الأصل.
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../anim/figure.dart';
import '../data/db.dart';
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

  Widget _num(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(controller: c, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: label)),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(
        title: const Text('تعديل الخطة'),
        backgroundColor: c.canvas,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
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
            itemBuilder: (_) => const [PopupMenuItem(value: 'reset', child: Text('إعادة الخطة الأصلية'))],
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
                                leading: ExerciseFigure(animKey: ex.animKey, size: 48, playing: false),
                                title: Text(ex.name, style: context.t.titleSmall),
                                subtitle: Text('$target · راحة ${pe.restSec} ث'),
                                onTap: () => _editTargets(pe, ex),
                                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                  IconButton(
                                    tooltip: 'بدّل',
                                    icon: const Icon(Icons.swap_horiz_rounded),
                                    onPressed: () async {
                                      final pick = await pickExercise(context, widget.db, title: 'بدّل ${ex.name} بـ');
                                      if (pick != null) {
                                        await widget.db.updatePlanExercise(pe.id,
                                            PlanExercisesCompanion(exerciseId: Value(pick.id)));
                                      }
                                    },
                                  ),
                                  IconButton(
                                    tooltip: 'احذف',
                                    icon: Icon(Icons.remove_circle_outline, color: c.danger),
                                    onPressed: () => widget.db.removePlanExercise(pe.id),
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
