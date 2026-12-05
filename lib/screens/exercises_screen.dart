import 'package:flutter/material.dart';

import '../data/db.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';

class ExercisesScreen extends StatelessWidget {
  final AppDb db;
  const ExercisesScreen({super.key, required this.db});

  static const _order = ['push_up_handles', 'pull_up_bar', 'jump_rope', 'bodyweight'];

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return StreamBuilder<List<Exercise>>(
      stream: db.watchExercises(),
      builder: (context, snap) {
        final list = snap.data ?? [];
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            ScreenHeader(kicker: '${list.length} حركة بأدواتك فقط', title: 'الحركات'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('اضغط على أي حركة لترى طريقة الأداء وتضيف رابط مقطع.', style: context.t.bodySmall),
            ),
            for (final eq in _order)
              if (list.any((e) => e.equipment == eq))
                SectionCard(
                  title: equipmentAr[eq],
                  trailing: Icon(_icon(eq), color: c.accent),
                  child: Column(
                    children: [
                      for (final (i, e) in list.where((e) => e.equipment == eq).indexed) ...[
                        if (i > 0) const Divider(),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => showExerciseSheet(context, db, e),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(e.name, style: context.t.titleSmall),
                                  Text(e.muscleGroup, style: context.t.bodySmall),
                                ]),
                              ),
                              if (e.videoUrl != null && e.videoUrl!.isNotEmpty)
                                Icon(Icons.play_circle_outline, color: c.accent)
                              else
                                Icon(Icons.chevron_left, color: c.inkMuted),
                            ]),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }

  IconData _icon(String eq) => switch (eq) {
        'jump_rope' => Icons.cable,
        'pull_up_bar' => Icons.horizontal_rule_rounded,
        'push_up_handles' => Icons.front_hand_outlined,
        _ => Icons.accessibility_new_rounded,
      };
}
