import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../anim/figure.dart';
import '../data/db.dart';
import '../data/seed.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';

const _order = ['push_up_handles', 'pull_up_bar', 'jump_rope', 'bodyweight'];

class ExercisesScreen extends StatefulWidget {
  final AppDb db;
  const ExercisesScreen({super.key, required this.db});
  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return StreamBuilder<List<Exercise>>(
      stream: widget.db.watchExercises(),
      builder: (context, snap) {
        final list = (snap.data ?? [])
            .where((e) => _q.isEmpty || e.name.contains(_q) || e.muscleGroup.contains(_q))
            .toList();
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            ScreenHeader(
              kicker: '${snap.data?.length ?? 0} حركة بأدواتك فقط',
              title: 'الحركات',
              trailing: FilledButton.tonalIcon(
                icon: const Icon(Icons.add_rounded),
                label: const Text('حركة خاصة'),
                onPressed: () => showCustomExerciseDialog(context, widget.db),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'ابحث باسم الحركة أو العضلة'),
                onChanged: (v) => setState(() => _q = v.trim()),
              ),
            ),
            for (final eq in _order)
              if (list.any((e) => e.equipment == eq))
                SectionCard(
                  title: equipmentAr[eq],
                  trailing: Icon(equipmentIcon(eq), color: c.accent),
                  child: Column(
                    children: [
                      for (final (i, e) in list.where((e) => e.equipment == eq).indexed) ...[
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
          Container(
            decoration: BoxDecoration(color: c.canvas, borderRadius: BorderRadius.circular(12)),
            child: ExerciseFigure(animKey: e.animKey, size: 56, playing: false),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, style: context.t.titleSmall),
              Text('${e.muscleGroup}${e.isCustom ? ' · خاصة بك' : ''}', style: context.t.bodySmall),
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
                      leading: ExerciseFigure(animKey: e.animKey, size: 44, playing: false),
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
