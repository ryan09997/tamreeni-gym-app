// "عندي ألم": اختيار المنطقة والمدة. التطبيق يستبدل الحركات التي تضغط عليها مؤقتًا.
import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/seed.dart';
import '../logic/dates.dart';
import '../ui/theme.dart';

Future<void> showPainSheet(BuildContext context, AppDb db) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PainSheet(db: db),
    );

class _PainSheet extends StatefulWidget {
  final AppDb db;
  const _PainSheet({required this.db});
  @override
  State<_PainSheet> createState() => _PainSheetState();
}

class _PainSheetState extends State<_PainSheet> {
  int _days = 3; // 0 = حتى ألغيه

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return StreamBuilder<List<PainFlag>>(
      stream: widget.db.watchActivePain(),
      builder: (context, snap) {
        final active = {for (final p in snap.data ?? <PainFlag>[]) p.region: p};
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('عندي ألم', style: context.t.headlineSmall),
              const SizedBox(height: 4),
              Text('اختر المنطقة، ويبدّل التطبيق الحركات التي تضغط عليها بحركات ألطف، أو يتخطاها إن لم يجد بديلًا.',
                  style: context.t.bodySmall),
              const SizedBox(height: 14),
              Text('المدة', style: context.t.titleSmall),
              const SizedBox(height: 6),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 3, label: Text('3 أيام')),
                  ButtonSegment(value: 7, label: Text('أسبوع')),
                  ButtonSegment(value: 0, label: Text('حتى ألغيه')),
                ],
                selected: {_days},
                onSelectionChanged: (s) => setState(() => _days = s.first),
              ),
              const SizedBox(height: 14),
              Text('المنطقة', style: context.t.titleSmall),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in painRegionsAr.entries)
                  FilterChip(
                    showCheckmark: false,
                    avatar: Icon(active.containsKey(e.key) ? Icons.healing_rounded : Icons.add_rounded,
                        size: 18, color: active.containsKey(e.key) ? c.peachInk : c.inkMuted),
                    label: Text(active[e.key]?.untilDate != null
                        ? '${e.value} · حتى ${dayMonthAr(parseYmd(active[e.key]!.untilDate!))}'
                        : e.value),
                    selected: active.containsKey(e.key),
                    selectedColor: c.peachTint,
                    onSelected: (on) {
                      if (on) {
                        final until =
                            _days == 0 ? null : ymd(DateTime.now().add(Duration(days: _days - 1)));
                        widget.db.setPain(e.key, until);
                      } else {
                        widget.db.clearPain(e.key);
                      }
                    },
                  ),
              ]),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: c.butterTint, borderRadius: BorderRadius.circular(14)),
                child: Text(
                  'إن كان الألم حادًا، أو مع تورم أو تنميل، أو استمر أكثر من أسبوع، فراجع طبيبًا أو أخصائي علاج طبيعي.',
                  style: context.t.bodySmall?.copyWith(color: c.butterInk),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}
