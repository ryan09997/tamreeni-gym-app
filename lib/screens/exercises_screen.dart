import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../anim/figure.dart';
import '../anim/body_map.dart';
import '../anim/media.dart';
import '../data/library.dart';
import '../logic/dates.dart';
import '../data/db.dart';
import '../data/seed.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';


class ExercisesScreen extends StatefulWidget {
  final AppDb db;
  const ExercisesScreen({super.key, required this.db});
  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  String _q = '';
  String? _goal; // معرف الهدف
  String? _muscle; // عضلة مختارة من الخريطة
  bool _showMap = false;
  Map<String, int> _week = {};

  @override
  void initState() {
    super.initState();
    _loadWeek();
  }

  Future<void> _loadWeek() async {
    final m = await widget.db.muscleSetsSince(ymd(weekStartSunday(DateTime.now())));
    if (mounted) setState(() => _week = m);
  }

  bool _match(Exercise e) {
    if (_q.isNotEmpty && !(e.name.contains(_q) || e.muscleGroup.contains(_q))) return false;
    if (_muscle != null && !csvSet(e.muscles).contains(_muscle) && !csvSet(e.muscles2).contains(_muscle)) return false;
    if (_goal != null) {
      final g = goals.firstWhere((g) => g.id == _goal);
      final byCat = g.categories.contains(e.category);
      final byMuscle = csvSet(e.muscles).intersection(g.muscles).isNotEmpty;
      if (!byCat && !byMuscle) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return StreamBuilder<List<Exercise>>(
      stream: widget.db.watchExercises(),
      builder: (context, snap) {
        final all = snap.data ?? [];
        final list = all.where(_match).toList();
        final filtered = _goal != null || _muscle != null || _q.isNotEmpty;
        final goal = _goal == null ? null : goals.firstWhere((g) => g.id == _goal);
        final worked = _week.keys.toSet();
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            ScreenHeader(
              kicker: '${all.length} حركة بأدواتك ووزن جسمك',
              title: 'الحركات',
              trailing: FilledButton.tonalIcon(
                icon: const Icon(Icons.add_rounded),
                label: const Text('حركة خاصة'),
                onPressed: () => showCustomExerciseDialog(context, widget.db),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: TextField(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'ابحث باسم الحركة أو العضلة'),
                onChanged: (v) => setState(() => _q = v.trim()),
              ),
            ),
            // الأهداف
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      avatar: Icon(Icons.accessibility_new_rounded, size: 18, color: c.accent),
                      label: Text(_muscle == null ? 'اختر من الجسم' : (muscleNamesAr[_muscle] ?? _muscle!)),
                      selected: _showMap || _muscle != null,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _showMap = !_showMap),
                    ),
                  ),
                  for (final g in goals)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(g.name),
                        selected: _goal == g.id,
                        onSelected: (v) => setState(() {
                          _goal = v ? g.id : null;
                          if (v) _muscle = null;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            if (_showMap)
              SectionCard(
                title: 'اضغط على العضلة اللي تبي تمرّنها',
                trailing: _muscle == null
                    ? null
                    : TextButton(onPressed: () => setState(() => _muscle = null), child: const Text('الكل')),
                child: Column(children: [
                  BodyMap(
                    height: 230,
                    selected: {if (_muscle != null) _muscle!},
                    secondary: worked,
                    onTap: (m) => setState(() {
                      _muscle = _muscle == m ? null : m;
                      _goal = null;
                    }),
                  ),
                  const SizedBox(height: 8),
                  Text(
                      worked.isEmpty
                          ? 'العضلات اللي تتمرّن عليها هالأسبوع بتتلوّن هنا.'
                          : 'الملوّن بخفة: عضلات اشتغلت عليها هالأسبوع.',
                      style: context.t.bodySmall),
                ]),
              ),
            if (goal != null)
              SectionCard(tone: goal.id == 'abs' || goal.id == 'fat' ? Tone.butter : Tone.accent, child: Text(goal.hint)),
            if (filtered)
              SectionCard(
                title: list.isEmpty ? 'لا توجد حركات مطابقة' : '${list.length} حركة',
                child: Column(children: [
                  for (final (i, e) in (list..sort((a, b) => _lvl(a.level).compareTo(_lvl(b.level)))).indexed) ...[
                    if (i > 0) const Divider(),
                    _ExerciseRow(db: widget.db, e: e),
                  ],
                ]),
              )
            else
              for (final cat in ['strength', 'abs', 'hiit', 'cardio', 'stretch'])
                if (list.any((e) => e.category == cat))
                  SectionCard(
                    title: categoryNamesAr[cat],
                    trailing: Icon(_catIcon(cat), color: c.accent),
                    child: Column(
                      children: [
                        for (final (i, e) in list.where((e) => e.category == cat).indexed) ...[
                          if (i > 0) const Divider(),
                          _ExerciseRow(db: widget.db, e: e),
                        ],
                      ],
                    ),
                  ),
          ],
        );
      },
    );
  }
}

int _lvl(String l) => switch (l) { 'beginner' => 0, 'intermediate' => 1, _ => 2 };

IconData _catIcon(String c) => switch (c) {
      'hiit' => Icons.local_fire_department_outlined,
      'abs' => Icons.center_focus_strong_outlined,
      'cardio' => Icons.directions_run_rounded,
      'stretch' => Icons.self_improvement_rounded,
      _ => Icons.fitness_center_rounded,
    };

IconData equipmentIcon(String eq) => switch (eq) {
      'jump_rope' => Icons.cable,
      'pull_up_bar' => Icons.horizontal_rule_rounded,
      'push_up_handles' => Icons.front_hand_outlined,
      _ => Icons.accessibility_new_rounded,
    };

class _ExerciseRow extends StatelessWidget {
  final AppDb db;
  final Exercise e;
  const _ExerciseRow({required this.db, required this.e});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => showExerciseSheet(context, db, e),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          ExerciseThumb(imageKey: e.imageKey, animKey: e.animKey, size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, style: context.t.titleSmall),
              Text('${e.muscleGroup} · ${levelNamesAr[e.level] ?? ''} · ${equipmentAr[e.equipment] ?? ''}${e.isCustom ? ' · خاصة بك' : ''}',
                  style: context.t.bodySmall),
            ]),
          ),
          if (e.videoUrl != null && e.videoUrl!.isNotEmpty) Icon(Icons.play_circle_outline, color: c.accent),
          Icon(Icons.chevron_left, color: c.inkMuted),
        ]),
      ),
    );
  }
}

/// اختيار حركة من المكتبة (للإضافة أو التبديل).
Future<Exercise?> pickExercise(BuildContext context, AppDb db, {required String title}) async {
  final all = await db.allExercises();
  if (!context.mounted) return null;
  return showModalBottomSheet<Exercise>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      var q = '';
      return StatefulBuilder(
        builder: (ctx, set) {
          final items = all.where((e) => q.isEmpty || e.name.contains(q) || e.muscleGroup.contains(q)).toList();
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.8,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(children: [Expanded(child: Text(title, style: ctx.t.titleMedium))]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'ابحث'),
                  onChanged: (v) => set(() => q = v.trim()),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final e = items[i];
                    return ListTile(
                      leading: ExerciseThumb(imageKey: e.imageKey, animKey: e.animKey, size: 44),
                      title: Text(e.name),
                      subtitle: Text('${e.muscleGroup} · ${equipmentAr[e.equipment] ?? ''}'),
                      onTap: () => Navigator.pop(ctx, e),
                    );
                  },
                ),
              ),
            ]),
          );
        },
      );
    },
  );
}

/// إنشاء حركة خاصة أو تعديلها.
Future<void> showCustomExerciseDialog(BuildContext context, AppDb db, {Exercise? edit}) async {
  final name = TextEditingController(text: edit?.name ?? '');
  final muscle = TextEditingController(text: edit?.muscleGroup ?? '');
  final cues = TextEditingController(text: edit?.cues ?? '');
  var equipment = edit?.equipment ?? 'bodyweight';
  var anim = edit?.animKey.isNotEmpty == true ? edit!.animKey : 'squat';
  var timed = edit?.timed ?? false;
  final stress = {...(edit?.stress ?? '').split(',').where((s) => s.isNotEmpty)};
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(edit == null ? 'حركة خاصة' : 'تعديل الحركة'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
              const SizedBox(height: 10),
              TextField(controller: muscle, decoration: const InputDecoration(labelText: 'العضلة (مثل: صدر)')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: equipment,
                decoration: const InputDecoration(labelText: 'الأداة'),
                items: [for (final e in equipmentAr.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => set(() => equipment = v ?? equipment),
              ),
              const SizedBox(height: 10),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('تكرارات')),
                  ButtonSegment(value: true, label: Text('ثوانٍ')),
                ],
                selected: {timed},
                onSelectionChanged: (s) => set(() => timed = s.first),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: cues, maxLines: 3, decoration: const InputDecoration(labelText: 'طريقة الأداء (اختياري)')),
              const SizedBox(height: 12),
              Text('الرسم المتحرك الأقرب', style: ctx.t.titleSmall),
              const SizedBox(height: 6),
              SizedBox(
                height: 76,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final k in figureAnims.keys)
                      GestureDetector(
                        onTap: () => set(() => anim = k),
                        child: Container(
                          margin: const EdgeInsetsDirectional.only(end: 6),
                          decoration: BoxDecoration(
                            color: anim == k ? ctx.c.accentTint : ctx.c.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: anim == k ? ctx.c.accent : ctx.c.hairline),
                          ),
                          child: ExerciseFigure(animKey: k, size: 72, playing: anim == k),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text('تضغط على (لتستبدلها عند الألم)', style: ctx.t.titleSmall),
              Wrap(spacing: 6, children: [
                for (final r in painRegionsAr.entries)
                  FilterChip(
                    showCheckmark: false,
                    label: Text(r.value),
                    selected: stress.contains(r.key),
                    onSelected: (v) => set(() => v ? stress.add(r.key) : stress.remove(r.key)),
                  ),
              ]),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    ),
  );
  if (ok != true || name.text.trim().isEmpty) return;
  if (edit == null) {
    await db.addCustomExercise(
      name: name.text.trim(),
      equipment: equipment,
      muscle: muscle.text.trim().isEmpty ? 'عام' : muscle.text.trim(),
      cues: cues.text.trim(),
      animKey: anim,
      timed: timed,
      stress: stress.toList(),
    );
  } else {
    await db.updateExercise(
      edit.id,
      ExercisesCompanion(
        name: Value(name.text.trim()),
        muscleGroup: Value(muscle.text.trim()),
        cues: Value(cues.text.trim()),
        equipment: Value(equipment),
        animKey: Value(anim),
        timed: Value(timed),
        stress: Value(stress.join(',')),
      ),
    );
  }
}
