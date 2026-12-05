import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../anim/body_map.dart';
import '../anim/exercise_video.dart';
import '../core/video.dart';
import '../data/library.dart';
import '../data/db.dart';
import '../data/seed.dart' show painRegionsAr;
import '../screens/exercises_screen.dart' show showCustomExerciseDialog;
import '../ui/theme.dart';

Set<String> csvSet(String s) => s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();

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

/// بطاقة بأسلوب Apple: سطح أبيض (أو رمادي داكن) بزوايا واسعة وبلا حدود ولا ظل.
/// إن أُعطيت onTap تنضغط بنعومة.
class SectionCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final Tone tone;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  const SectionCard({
    super.key,
    this.title,
    required this.child,
    this.tone = Tone.plain,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg) = switch (tone) {
      Tone.plain => (c.card, c.ink),
      Tone.accent => (c.accentTint, c.ink),
      Tone.peach => (c.peachTint, c.peachInk),
      Tone.butter => (c.butterTint, c.butterInk),
    };
    Widget body = Container(
      padding: padding,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(22)),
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
    if (onTap != null) body = Pressable(onTap: onTap!, child: body);
    return Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 6), child: body);
  }
}

/// يصغر قليلًا عند اللمس ثم يرجع بنعومة (إحساس iOS).
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const Pressable({super.key, required this.child, required this.onTap, this.scale = 0.97});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => _set(true),
        onTapUp: widget.onTap == null ? null : (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: Duration(milliseconds: _down ? 90 : 220),
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: _down ? 0.85 : 1,
            duration: const Duration(milliseconds: 120),
            child: widget.child,
          ),
        ),
      );
}

/// عنوان كبير على طريقة iOS: سطر صغير فوق عنوان عريض.
class ScreenHeader extends StatelessWidget {
  final String kicker, title;
  final Widget? trailing;
  const ScreenHeader({super.key, required this.kicker, required this.title, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 16, 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(kicker.toUpperCase(),
                  style: context.t.labelMedium?.copyWith(color: context.c.inkMuted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(title, style: context.t.displaySmall),
            ]),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

/// عنوان قسم صغير فوق مجموعة بطاقات (مثل إعدادات iOS).
class GroupLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const GroupLabel(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 12, 4),
        child: Row(children: [
          Expanded(child: Text(text, style: context.t.titleLarge)),
          if (trailing != null) trailing!,
        ]),
      );
}

/// زر كبير بعرض كامل.
class BigButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool secondary;
  final Color? color, foreground;
  const BigButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.secondary = false,
    this.color,
    this.foreground,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bg = color ?? (secondary ? c.cardStrong : c.accent);
    final fg = foreground ?? (secondary ? c.ink : Colors.white);
    return Pressable(
      onTap: onPressed,
      child: Container(
        height: 58,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(29)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, color: fg, size: 24), const SizedBox(width: 8)],
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.t.labelLarge?.copyWith(color: fg, fontSize: 18)),
          ),
        ]),
      ),
    );
  }
}

/// مربع كبير ملوّن بأيقونة وعنوان (اختصارات الشاشة).
class ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color color;
  final VoidCallback onTap;
  const ActionTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 12),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.titleMedium),
          if (subtitle != null)
            Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.bodySmall),
        ]),
      ),
    );
  }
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
          Flexible(
            child: Text(value,
                maxLines: 2, overflow: TextOverflow.ellipsis, style: context.t.displaySmall?.copyWith(color: color)),
          ),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: c.cardStrong.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          Icon(icon, size: 22, color: c.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value, style: context.t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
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
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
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

/// صفحة سفلية بتفاصيل الحركة: رسم متحرك، وخطوات، وأخطاء شائعة، ورابط مقطع.
Future<void> showExerciseSheet(BuildContext context, AppDb db, Exercise e) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final c = ctx.c;
      final steps = e.steps.split('\n').where((s) => s.trim().isNotEmpty).toList();
      final mistakes = e.mistakes.split('\n').where((s) => s.trim().isNotEmpty).toList();
      final stress = e.stress.split(',').where((s) => s.isNotEmpty).map((s) => painRegionsAr[s] ?? s).toList();
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(ctx).viewInsets.bottom),
          children: [
            ExerciseVideo(exercise: e, height: 240),
            const SizedBox(height: 12),
            BigButton(
              label: inAppVideoSupported ? 'افتح المقطع في يوتيوب بالصوت' : 'شاهد طريقة الأداء بالفيديو',
              icon: Icons.play_circle_fill_rounded,
              secondary: inAppVideoSupported,
              onPressed: () async {
                final ok = await openExerciseVideo(e);
                if (!ok && ctx.mounted) toast(ctx, 'ما قدرت أفتح يوتيوب. تأكد من الإنترنت.');
              },
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text(e.name, style: ctx.t.headlineSmall)),
              IconButton(
                tooltip: 'تعديل',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await showCustomExerciseDialog(context, db, edit: e);
                },
              ),
            ]),
            Wrap(spacing: 6, runSpacing: 6, children: [
              Chip(label: Text(equipmentAr[e.equipment] ?? e.equipment)),
              Chip(label: Text(e.muscleGroup)),
              if (e.timed) const Chip(label: Text('بالثواني')),
              Chip(label: Text(levelNamesAr[e.level] ?? e.level)),
              if (e.category != 'strength') Chip(label: Text(categoryNamesAr[e.category] ?? e.category)),
            ]),
            if (e.muscles.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  BodyMap(primary: csvSet(e.muscles), secondary: csvSet(e.muscles2), height: 170),
                  const SizedBox(height: 8),
                  Text(
                    'تشتغل: ${csvSet(e.muscles).map((m) => muscleNamesAr[m] ?? m).join('، ')}'
                    '${e.muscles2.isEmpty ? '' : ' · وتساعد: ${csvSet(e.muscles2).map((m) => muscleNamesAr[m] ?? m).join('، ')}'}',
                    textAlign: TextAlign.center,
                    style: ctx.t.bodySmall,
                  ),
                ]),
              ),
            ],
            if (e.easier.isNotEmpty || e.harder.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(children: [
                if (e.easier.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.south_rounded, size: 18),
                      label: const Text('نسخة أسهل'),
                      onPressed: () async {
                        final x = await db.exerciseById(e.easier);
                        if (x != null && ctx.mounted) {
                          Navigator.pop(ctx);
                          showExerciseSheet(context, db, x);
                        }
                      },
                    ),
                  ),
                if (e.easier.isNotEmpty && e.harder.isNotEmpty) const SizedBox(width: 8),
                if (e.harder.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.north_rounded, size: 18),
                      label: const Text('نسخة أصعب'),
                      onPressed: () async {
                        final x = await db.exerciseById(e.harder);
                        if (x != null && ctx.mounted) {
                          Navigator.pop(ctx);
                          showExerciseSheet(context, db, x);
                        }
                      },
                    ),
                  ),
              ]),
            ],
            const SizedBox(height: 12),
            if (steps.isNotEmpty) ...[
              Text('الخطوات', style: ctx.t.titleSmall),
              const SizedBox(height: 6),
              for (final (i, st) in steps.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.accentTint, shape: BoxShape.circle),
                      child: Text('${i + 1}', style: ctx.t.labelMedium?.copyWith(color: c.accent)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(st)),
                  ]),
                ),
              const SizedBox(height: 8),
            ] else ...[
              Text('طريقة الأداء', style: ctx.t.titleSmall),
              const SizedBox(height: 4),
              Text(e.cues),
              const SizedBox(height: 8),
            ],
            if (mistakes.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(color: c.peachTint, borderRadius: BorderRadius.circular(14)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('تجنّب', style: ctx.t.titleSmall?.copyWith(color: c.peachInk)),
                  for (final m in mistakes) Text('• $m', style: TextStyle(color: c.peachInk)),
                ]),
              ),
            if (steps.isNotEmpty && e.cues.isNotEmpty)
              FoldCardInline(title: 'تفاصيل أكثر', child: Text(e.cues)),
            if (stress.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('تضغط على: ${stress.join('، ')} (تُستبدل تلقائيًا عند تفعيل "عندي ألم")',
                    style: ctx.t.bodySmall),
              ),
            const SizedBox(height: 4),
            Wrap(spacing: 8, runSpacing: 8, children: [
              TextButton.icon(
                icon: const Icon(Icons.link),
                label: Text(e.videoUrl == null || e.videoUrl!.isEmpty ? 'ثبّت مقطعًا تفضّله لهذه الحركة' : 'غيّر المقطع المثبّت'),
                onPressed: () async {
                  final ctrl = TextEditingController(text: e.videoUrl ?? '');
                  final url = await showDialog<String>(
                    context: ctx,
                    builder: (d) => AlertDialog(
                      title: const Text('رابط المقطع (YouTube أو غيره)'),
                      content: TextField(
                          controller: ctrl, textDirection: TextDirection.ltr, keyboardType: TextInputType.url),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
                        FilledButton(onPressed: () => Navigator.pop(d, ctrl.text.trim()), child: const Text('حفظ')),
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
      );
    },
  );
}

/// قسم قابل للطي داخل صفحة (بلا هامش البطاقة).
class FoldCardInline extends StatelessWidget {
  final String title;
  final Widget child;
  const FoldCardInline({super.key, required this.title, required this.child});
  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: Text(title, style: context.t.titleSmall),
          children: [child],
        ),
      );
}

/// خطوات الأداء مرقّمة وواضحة (تظهر داخل الجلسة تحت المقطع).
class StepsCard extends StatelessWidget {
  final Exercise exercise;
  const StepsCard({super.key, required this.exercise});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final steps = exercise.steps.split('\n').where((s) => s.trim().isNotEmpty).toList();
    final mistakes = exercise.mistakes.split('\n').where((s) => s.trim().isNotEmpty).toList();
    if (steps.isEmpty && exercise.cues.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('كيف تسويها', style: context.t.titleSmall),
        const SizedBox(height: 8),
        if (steps.isEmpty)
          Text(exercise.cues)
        else
          for (final (i, st) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                  child: Text('${i + 1}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(st, style: context.t.bodyLarge)),
              ]),
            ),
        if (mistakes.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.warning_amber_rounded, size: 20, color: c.peachInk),
            const SizedBox(width: 8),
            Expanded(
                child: Text('انتبه: ${mistakes.first}', style: context.t.bodyMedium?.copyWith(color: c.peachInk))),
          ]),
        ],
      ]),
    );
  }
}
