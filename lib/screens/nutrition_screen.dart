import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/db.dart';
import '../logic/calc.dart';
import '../logic/dates.dart';
import '../ui/theme.dart';
import '../data/foods_sa.dart';
import '../widgets/common.dart';
import '../widgets/food_picker.dart';
import 'food_photo_screen.dart';

const dayTypesAr = {'normal': 'عادي', 'big': 'كبير', 'low': 'شهية قليلة'};

class NutritionScreen extends StatefulWidget {
  final AppDb db;
  const NutritionScreen({super.key, required this.db});
  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  DateTime _date = DateTime.now();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _note = TextEditingController();
  String _dayType = 'normal';

  @override
  void initState() {
    super.initState();
    _loadDay();
  }

  Future<void> _loadDay() async {
    final n = await widget.db.nutritionFor(ymd(_date));
    setState(() {
      _kcal.text = n?.calories.toString() ?? '';
      _protein.text = n?.proteinG.toString() ?? '';
      _note.text = n?.note ?? '';
      _dayType = n?.dayType ?? 'normal';
    });
  }

  Future<void> _save() async {
    final k = int.tryParse(_kcal.text) ?? 0;
    final p = int.tryParse(_protein.text) ?? 0;
    if (k == 0 && p == 0) return toast(context, 'أدخل السعرات أو البروتين');
    await widget.db.saveNutrition(ymd(_date), k, p, _dayType, _note.text.trim());
    if (mounted) {
      FocusScope.of(context).unfocus();
      toast(context, 'حُفظ يوم ${ymd(_date)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserProfileData>(
      stream: widget.db.watchProfile(),
      builder: (context, ps) {
        if (!ps.hasData) return const Center(child: CircularProgressIndicator());
        final prof = ps.data!;
        final today = DateTime.now();
        final week = planWeek(parseYmd(prof.startDate), today);
        final proteinTarget = proteinTargetForWeek(week, prof.goalProteinG);
        final minProtein = minProteinForWeek(week, prof.minDayProteinG);
        final ws = weekStartSunday(today);
        final from = ymd(today.subtract(const Duration(days: 13)).isBefore(ws)
            ? today.subtract(const Duration(days: 13))
            : ws);
        return StreamBuilder<List<DailyNutritionData>>(
          stream: widget.db.watchNutritionRange(from, ymd(ws.add(const Duration(days: 6)))),
          builder: (context, ns) {
            final rows = ns.data ?? [];
            final kcalByDate = {for (final r in rows) r.date: r.calories};
            final thisWeek = {
              for (final r in rows)
                if (!parseYmd(r.date).isBefore(ws)) r.date: r.calories
            };
            final b = weekBudget(prof.weeklyBudgetKcal, thisWeek, today);
            final lowStreak = consecutiveLowDays(kcalByDate, today.subtract(const Duration(days: 1)), prof.minDayKcal);
            final todayRow = rows.where((r) => r.date == ymd(today)).firstOrNull;
            final ratio = (b.consumed / b.budget).clamp(0.0, 1.0);
            final c = context.c;
            final over = b.remaining < 0;
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                ScreenHeader(
                  kicker: 'من ${dayMonthAr(ws)} إلى ${dayMonthAr(ws.add(const Duration(days: 6)))}',
                  title: 'الأكل',
                ),
                SectionCard(
                  tone: Tone.accent,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    BigNumber(
                      label: over ? 'تجاوزت ميزانية الأسبوع بـ' : 'المتبقي من ميزانية الأسبوع',
                      value: _fmt(b.remaining.abs()),
                      unit: 'سعرة',
                      color: over ? c.danger : c.ink,
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 10,
                        backgroundColor: c.canvas,
                        color: over ? c.danger : c.accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('${_fmt(b.consumed)} من ${_fmt(b.budget)} · ${b.daysLogged} من 7 أيام مسجلة',
                        style: context.t.bodySmall),
                    const SizedBox(height: 12),
                    Row(children: [
                      StatTile(
                        icon: Icons.calendar_view_week_rounded,
                        value: b.perRemainingDay == null ? 'اكتمل' : '~${_fmt(b.perRemainingDay!)}',
                        label: b.perRemainingDay == null ? 'أسبوع جديد غدًا' : 'لكل يوم متبقٍ',
                      ),
                      const SizedBox(width: 8),
                      StatTile(icon: Icons.egg_alt_outlined, value: '~$proteinTarget غ', label: 'بروتين اليوم'),
                    ]),
                    if (todayRow != null) ...[
                      const SizedBox(height: 10),
                      Text('اليوم: ${_fmt(todayRow.calories)} سعرة و${todayRow.proteinG} غ بروتين',
                          style: context.t.bodyMedium),
                    ],
                  ]),
                ),
                if (lowStreak >= 2)
                  SectionCard(
                    tone: Tone.peach,
                    child: Text(
                        'مرّت $lowStreak أيام متتالية تحت ${prof.minDayKcal} سعرة. اجعل اليوم "يومًا عاديًا". وإن كانت قلة الشهية مفاجئة أو معها دوخة، فراجع طبيبًا.'),
                  ),
                _foodCard(context),
                SectionCard(
                  title: 'أو اكتب إجمالي يومك',
                  trailing: TextButton.icon(
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(ymd(_date) == ymd(DateTime.now()) ? 'اليوم' : dayMonthAr(_date)),
                    onPressed: () async {
                      final d = await showDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate: DateTime(2024),
                          lastDate: DateTime.now().add(const Duration(days: 1)));
                      if (d != null) {
                        _date = d;
                        _loadDay();
                      }
                    },
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _kcal,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(labelText: 'السعرات', suffixText: 'سعرة'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _protein,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(labelText: 'البروتين', suffixText: 'غ'),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: dayTypesAr.entries
                          .map((e) => ButtonSegment(value: e.key, label: Text(e.value)))
                          .toList(),
                      selected: {_dayType},
                      onSelectionChanged: (s) => setState(() => _dayType = s.first),
                    ),
                    const SizedBox(height: 8),
                    Text(_dayTypeHint(_dayType, prof, minProtein), style: context.t.bodySmall),
                    const SizedBox(height: 12),
                    TextField(controller: _note, decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)')),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _save, child: const Text('حفظ')),
                  ]),
                ),
                if (rows.isNotEmpty)
                  SectionCard(
                    title: 'آخر الأيام',
                    child: Column(
                      children: rows.reversed.map((r) {
                        final low = r.calories > 0 && r.calories < prof.minDayKcal;
                        final lowP = r.proteinG > 0 && r.proteinG < minProtein;
                        final warn = low || lowP;
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            _date = parseYmd(r.date);
                            _loadDay();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(children: [
                              Container(
                                width: 8,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: warn ? c.peachInk : c.accent,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${weekdayNamesAr[parseYmd(r.date).weekday]} ${dayMonthAr(parseYmd(r.date))} · ${dayTypesAr[r.dayType] ?? r.dayType}',
                                      style: context.t.titleSmall),
                                  Text(
                                      '${_fmt(r.calories)} سعرة · ${r.proteinG} غ بروتين'
                                      '${low ? ' · تحت الحد الأدنى' : ''}${lowP ? ' · بروتين قليل' : ''}',
                                      style: context.t.bodySmall?.copyWith(color: warn ? c.peachInk : null)),
                                ]),
                              ),
                            ]),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                FoldCard(
                  title: 'أيام مقترحة بأكل سعودي',
                  icon: Icons.restaurant_menu_rounded,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final (t, items) in sampleDays) ...[
                      Text(t, style: context.t.titleSmall),
                      for (final i in items) Text('• $i'),
                      const SizedBox(height: 8),
                    ],
                    Text('أرقام تقديرية. المهم: البروتين في كل وجبة، ونص كمية الرز المعتادة.', style: context.t.bodySmall),
                  ]),
                ),
                const FoldCard(
                  title: 'قواعد سريعة',
                  icon: Icons.lightbulb_outline,
                  child: Text('• ابدأ كل وجبة بالبروتين.\n'
                      '• بعد يوم كبير: لا تجويع. خفّض 200–300 سعرة فقط في اليومين التاليين أو تجاهل الفرق.\n'
                      '• طريقة الكف: كفّا بروتين، وقبضة نشويات، وكفّان خضار، وإبهام دهون.\n'
                      '• إن وصلت ~150غ بروتين فقد ربحت اليوم حتى لو كان فوضويًا.\n'
                      '• البروتين تدريجيًا: ~100غ (أسبوع 1–2)، ~125غ (3–4)، ~150غ من الأسبوع 5.'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _foodCard(BuildContext context) {
    final c = context.c;
    final date = ymd(_date);
    return StreamBuilder<List<FoodLog>>(
      stream: widget.db.watchFoodLogs(date),
      builder: (context, snap) {
        final logs = snap.data ?? [];
        final kcal = logs.fold(0, (a, f) => a + f.calories);
        final prot = logs.fold(0, (a, f) => a + f.proteinG);
        return SectionCard(
          title: ymd(_date) == ymd(DateTime.now()) ? 'وش أكلت اليوم؟' : 'أكل ${dayMonthAr(_date)}',
          trailing: logs.isEmpty ? null : Text('$kcal سعرة · $prot غ', style: context.t.labelMedium),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final m in mealsAr)
              if (logs.any((f) => f.meal == m)) ...[
                Text(m, style: context.t.labelMedium?.copyWith(color: c.inkMuted)),
                for (final f in logs.where((f) => f.meal == m))
                  Row(children: [
                    Expanded(child: Text('${f.name}${f.qty == 1 ? '' : ' ×${f.qty}'}')),
                    Text('${f.calories} · ${f.proteinG}غ', style: context.t.bodySmall),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.close_rounded, size: 18, color: c.inkMuted),
                      onPressed: () async {
                        await widget.db.removeFood(f);
                        _loadDay();
                      },
                    ),
                  ]),
                const SizedBox(height: 6),
              ],
            const SizedBox(height: 4),
            BigButton(
              label: 'صوّر أكلك واحسب السعرات',
              icon: Icons.photo_camera_rounded,
              onPressed: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                    fullscreenDialog: true, builder: (_) => FoodPhotoScreen(db: widget.db, date: date)));
                _loadDay();
              },
            ),
            const SizedBox(height: 10),
            BigButton(
              label: 'اختر من الأكلات السعودية',
              icon: Icons.search_rounded,
              secondary: true,
              onPressed: () async {
                await showFoodPicker(context, widget.db, date);
                _loadDay();
              },
            ),
            const SizedBox(height: 10),
            Text('بروتين بضغطة', style: context.t.labelMedium?.copyWith(color: c.inkMuted)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final f in quickProtein)
                ActionChip(
                  backgroundColor: c.cardStrong,
                  elevation: 0,
                  pressElevation: 0,
                  avatar: Icon(Icons.bolt_rounded, size: 18, color: c.accent),
                  label: Text('${f.name} +${f.protein}غ'),
                  onPressed: () async {
                    await widget.db.addFood(date, '${f.name} (${f.portion})', 1, f.kcal, f.protein, guessMeal());
                    _loadDay();
                  },
                ),
            ]),
          ]),
        );
      },
    );
  }

  String _fmt(int n) {
    final s = n.toString();
    return s.length > 3 ? '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}' : s;
  }

  String _dayTypeHint(String t, UserProfileData p, int minProtein) => switch (t) {
        'big' => 'حتى ~2,800 سعرة. ابدأ بالبروتين والخضار ثم كُل ما تريد. ليس فشلًا، فهو داخل الميزانية.',
        'low' => 'لا تقل عن ${p.minDayKcal} سعرة و$minProtein غ بروتين. أكل سهل: لبن، زبادي، بيض، تونة، تمر، شيك حليب وموز.',
        _ => '~${p.goalCalories} سعرة و${p.goalProteinG}غ بروتين (الهدف الكامل).',
      };
}
