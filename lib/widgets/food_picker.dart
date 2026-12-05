// اختيار أكلة سعودية وإضافتها لسجل اليوم.
import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/foods_sa.dart';
import '../ui/theme.dart';

const mealsAr = ['فطور', 'غداء', 'عشاء', 'سناك'];

String guessMeal() {
  final h = DateTime.now().hour;
  if (h < 11) return 'فطور';
  if (h < 17) return 'غداء';
  if (h < 23) return 'عشاء';
  return 'سناك';
}

/// يسأل عن الكمية والوجبة ثم يضيف.
Future<bool> addFoodDialog(BuildContext context, AppDb db, String date, Food f) async {
  var qty = 1.0;
  var meal = guessMeal();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(f.name),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('الحصة: ${f.portion}', style: ctx.t.bodySmall),
          const SizedBox(height: 12),
          Wrap(spacing: 6, children: [
            for (final q in [0.5, 1.0, 1.5, 2.0])
              ChoiceChip(
                showCheckmark: false,
                label: Text(q == 0.5 ? 'نص' : (q == 1 ? 'حصة' : (q == 1.5 ? 'حصة ونص' : 'حصتين'))),
                selected: qty == q,
                onSelected: (_) => set(() => qty = q),
              ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [
            for (final m in mealsAr)
              ChoiceChip(showCheckmark: false, label: Text(m), selected: meal == m, onSelected: (_) => set(() => meal = m)),
          ]),
          const SizedBox(height: 12),
          Text('≈ ${(f.kcal * qty).round()} سعرة · ${(f.protein * qty).round()} غ بروتين', style: ctx.t.titleMedium),
          Text('رقم تقديري. الطبخ والكمية يغيّرونه.', style: ctx.t.bodySmall),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('أضف')),
        ],
      ),
    ),
  );
  if (ok != true) return false;
  await db.addFood(date, f.name, qty, (f.kcal * qty).round(), (f.protein * qty).round(), meal);
  return true;
}

Future<bool> showFoodPicker(BuildContext context, AppDb db, String date) async {
  final added = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _Picker(db: db, date: date),
  );
  return added == true;
}

class _Picker extends StatefulWidget {
  final AppDb db;
  final String date;
  const _Picker({required this.db, required this.date});
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String _q = '';
  String? _cat;
  bool _added = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final list = saFoods.where((f) => (_cat == null || f.cat == _cat) && (_q.isEmpty || f.name.contains(_q))).toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (_, scroll) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(children: [
            Expanded(child: Text('أكلات سعودية', style: context.t.titleLarge)),
            TextButton(onPressed: () => Navigator.pop(context, _added), child: const Text('تم')),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'ابحث: كبسة، شاورما، تميس...'),
            onChanged: (v) => setState(() => _q = v.trim()),
          ),
        ),
        SizedBox(
          height: 50,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            children: [
              for (final cat in [null, ...foodCats])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: Text(cat ?? 'الكل'),
                    selected: _cat == cat,
                    onSelected: (_) => setState(() => _cat = cat),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: list.length,
            separatorBuilder: (_, __) => Divider(color: c.hairline, height: 1),
            itemBuilder: (_, i) {
              final f = list[i];
              final ratio = f.kcal == 0 ? 0 : f.protein * 4 / f.kcal;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(f.name),
                subtitle: Text('${f.portion} · ${f.kcal} سعرة · ${f.protein} غ بروتين'),
                trailing: ratio >= 0.3
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: c.accentTint, borderRadius: BorderRadius.circular(10)),
                        child: Text('بروتين عالي', style: context.t.labelSmall?.copyWith(color: c.accent)),
                      )
                    : const Icon(Icons.add_circle_outline),
                onTap: () async {
                  if (await addFoodDialog(context, widget.db, widget.date, f)) {
                    _added = true;
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('أُضيف: ${f.name}')));
                    }
                  }
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}
