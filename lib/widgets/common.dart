import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/db.dart';
import '../ui/theme.dart';

/// يطلب رقمًا صحيحًا من المستخدم.
Future<int?> askInt(BuildContext context, String title, {int? initial, String? suffix}) async {
  final c = TextEditingController(text: initial?.toString() ?? '');
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(suffixText: suffix),
        onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, int.tryParse(c.text)), child: const Text('حفظ')),
      ],
    ),
  );
}

void toast(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

enum Tone { plain, accent, peach, butter }

/// بطاقة هادئة: لون card وحد رفيع وبلا ظل (انظر DESIGN.md).
class SectionCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final Tone tone;
  final Widget? trailing;
  const SectionCard({super.key, this.title, required this.child, this.tone = Tone.plain, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, border, fg) = switch (tone) {
      Tone.plain => (c.card, c.hairline, c.ink),
      Tone.accent => (c.accentTint, c.accentTint, c.ink),
      Tone.peach => (c.peachTint, c.peachTint, c.peachInk),
      Tone.butter => (c.butterTint, c.butterTint, c.butterInk),
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: fg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Row(children: [
                Expanded(child: Text(title!, style: context.t.titleMedium?.copyWith(color: fg))),
                if (trailing != null) trailing!,
              ]),
              const SizedBox(height: 10),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// عنوان الشاشة: سطر صغير فوق عنوان كبير.
class ScreenHeader extends StatelessWidget {
  final String kicker, title;
  final Widget? trailing;
  const ScreenHeader({super.key, required this.kicker, required this.title, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(kicker, style: context.t.bodySmall),
              const SizedBox(height: 2),
              Text(title, style: context.t.headlineSmall),
            ]),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

/// رقم كبير مع تسمية: يجيب عن سؤال الشاشة الأساسي.
class BigNumber extends StatelessWidget {
  final String value, label;
  final String? unit;
  final Color? color;
  const BigNumber({super.key, required this.value, required this.label, this.unit, this.color});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: context.t.bodySmall),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(value, style: context.t.displaySmall?.copyWith(color: color)),
          if (unit != null) ...[
            const SizedBox(width: 6),
            Text(unit!, style: context.t.bodySmall),
          ],
        ]),
      ]);
}

/// خانة إحصاء صغيرة.
class StatTile extends StatelessWidget {
  final IconData icon;
  final String value, label;
  const StatTile({super.key, required this.icon, required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.canvas.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          Icon(icon, size: 20, color: c.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value, style: context.t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(label, style: context.t.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// نقاط التقدم: ممتلئة لما أُنجز.
class Dots extends StatelessWidget {
  final int done, total;
  final double size;
  const Dots({super.key, required this.done, required this.total, this.size = 10});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      children: List.generate(
        total,
        (i) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i < done ? c.accent : Colors.transparent,
            border: Border.all(color: i < done ? c.accent : c.hairline, width: 1.5),
          ),
        ),
      ),
    );
  }
}

/// بطاقة قابلة للطي للقواعد والنصوص الطويلة.
class FoldCard extends StatelessWidget {
  final String title;
  final Widget child;
  final IconData icon;
  final Tone tone;
  const FoldCard({super.key, required this.title, required this.child, this.icon = Icons.info_outline, this.tone = Tone.plain});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg) = switch (tone) {
      Tone.butter => (c.butterTint, c.butterInk),
      Tone.peach => (c.peachTint, c.peachInk),
      Tone.accent => (c.accentTint, c.accent),
      Tone.plain => (c.card, c.ink),
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone == Tone.plain ? c.hairline : bg),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Icon(icon, color: fg),
          title: Text(title, style: context.t.titleSmall?.copyWith(color: fg)),
          iconColor: fg,
          collapsedIconColor: fg,
          shape: const RoundedRectangleBorder(),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [DefaultTextStyle.merge(style: TextStyle(color: fg), child: child)],
        ),
      ),
    );
  }
}

/// يحصر المحتوى بعرض مريح على الكمبيوتر.
class Constrained extends StatelessWidget {
  final Widget child;
  const Constrained({super.key, required this.child});
  @override
  Widget build(BuildContext context) =>
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: child));
}

const equipmentAr = {
  'push_up_handles': 'مقابض بوش أب',
  'jump_rope': 'حبل قفز',
  'pull_up_bar': 'عقلة',
  'bodyweight': 'وزن الجسم',
};

/// صفحة سفلية بتفاصيل الحركة ورابط المقطع.
Future<void> showExerciseSheet(BuildContext context, AppDb db, Exercise e) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(e.name, style: ctx.t.headlineSmall),
            const SizedBox(height: 4),
            Wrap(spacing: 6, children: [
              Chip(label: Text(equipmentAr[e.equipment] ?? e.equipment)),
              Chip(label: Text(e.muscleGroup)),
            ]),
            const SizedBox(height: 8),
            Text('طريقة الأداء', style: ctx.t.titleSmall),
            const SizedBox(height: 4),
            Text(e.cues),
            const SizedBox(height: 10),
            Text('ماذا يعرض المقطع التوضيحي', style: ctx.t.titleSmall),
            const SizedBox(height: 4),
            Text(e.videoHint, style: ctx.t.bodyMedium?.copyWith(color: ctx.c.inkMuted)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (e.videoUrl != null && e.videoUrl!.isNotEmpty)
                FilledButton.icon(
                  icon: const Icon(Icons.play_circle),
                  label: const Text('افتح المقطع'),
                  onPressed: () => launchUrl(Uri.parse(e.videoUrl!), mode: LaunchMode.externalApplication),
                ),
              OutlinedButton.icon(
                icon: const Icon(Icons.link),
                label: Text(e.videoUrl == null || e.videoUrl!.isEmpty ? 'أضف رابط مقطع' : 'غيّر الرابط'),
                onPressed: () async {
                  final c = TextEditingController(text: e.videoUrl ?? '');
                  final url = await showDialog<String>(
                    context: ctx,
                    builder: (d) => AlertDialog(
                      title: const Text('رابط المقطع (YouTube أو غيره)'),
                      content: TextField(
                          controller: c, textDirection: TextDirection.ltr, keyboardType: TextInputType.url),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
                        FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('حفظ')),
                      ],
                    ),
                  );
                  if (url != null) {
                    await db.setVideoUrl(e.id, url.isEmpty ? null : url);
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
              ),
            ]),
          ],
        ),
      ),
    ),
  );
}
