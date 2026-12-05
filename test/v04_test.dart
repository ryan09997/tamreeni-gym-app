import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/db.dart';
import 'package:gym_app/data/library.dart';
import 'package:gym_app/data/templates.dart';
import 'package:gym_app/logic/progress.dart';

AppDb memDb() => AppDb(NativeDatabase.memory());

void main() {
  test('المكتبة: كل الروابط (أسهل/أصعب/بدائل/قوالب) تشير لحركات موجودة', () async {
    final db = memDb();
    final ids = {for (final e in await db.allExercises()) e.id};
    for (final e in await db.allExercises()) {
      for (final ref in [e.easier, e.harder, ...e.alternatives.split(',')].where((r) => r.isNotEmpty)) {
        expect(ids.contains(ref), isTrue, reason: '${e.id} → $ref');
      }
      for (final m in [...e.muscles.split(','), ...e.muscles2.split(',')].where((m) => m.isNotEmpty)) {
        expect(muscleNamesAr.containsKey(m), isTrue, reason: '${e.id} عضلة $m');
      }
    }
    for (final t in planTemplates) {
      for (final (_, _, items) in t.days) {
        for (final it in items) {
          expect(ids.contains(it.$1), isTrue, reason: '${t.id} → ${it.$1}');
        }
      }
    }
    // كل حركة جديدة لها صورة
    expect((await db.allExercises()).where((e) => e.imageKey.isNotEmpty).length, greaterThan(55));
    await db.close();
  });

  test('جدول من قالب يتفعّل، ونرجع للأصلي', () async {
    final db = memDb();
    final t = planTemplates.firstWhere((t) => t.id == 'fat_hiit');
    final id = await db.createPlan(t.name, template: t);
    expect(await db.activePlanId(), id);
    final days = await db.watchPlanDays().first;
    expect(days.map((d) => d.title).toList(), ['دائرة HIIT A', 'قوة علوي + بطن', 'دائرة HIIT B', 'أرجل + حبل']);
    expect((await db.dayExercises(days.first.id)).length, 6);
    // تعديل الشدة
    final before = (await db.dayExercises(days[1].id)).first.$1;
    await db.adjustDayIntensity(days[1].id, 1);
    final after = (await db.dayExercises(days[1].id)).first.$1;
    expect(after.sets, before.sets + 1);
    expect(after.restSec, before.restSec - 15);
    // الأصلي لم يتأثر
    await db.setActivePlan('plan_home_v1');
    expect((await db.watchPlanDays().first).length, 4);
    expect((await db.dayExercises('day_upper_a')).length, 6);
    // نسخ وحذف
    final copy = await db.createPlan('نسخة', copyFrom: id);
    expect((await db.watchPlanDays().first).length, 4);
    await db.deletePlan(copy);
    expect(await db.activePlanId(), 'plan_home_v1');
    await db.close();
  });

  test('سجل الأكل يحدّث إجمالي اليوم', () async {
    final db = memDb();
    await db.addFood('2026-12-06', 'كبسة دجاج', 1, 750, 38, 'غداء');
    await db.addFood('2026-12-06', 'زبادي يوناني', 1, 100, 17, 'سناك');
    var n = await db.nutritionFor('2026-12-06');
    expect(n!.calories, 850);
    expect(n.proteinG, 55);
    final logs = await db.watchFoodLogs('2026-12-06').first;
    await db.removeFood(logs.first);
    n = await db.nutritionFor('2026-12-06');
    expect(n!.calories, 100);
    await db.close();
  });

  test('السلسلة والإنجازات واقتراح الزيادة', () async {
    final db = memDb();
    final today = DateTime(2026, 12, 10);
    for (final d in ['2026-12-08', '2026-12-09', '2026-12-10']) {
      await db.sessionFor(d, 'day_upper_a');
    }
    await db.saveSteps('2026-12-07', 9000, 'manual');
    final sessions = await db.allSessions();
    final steps = await db.watchStepsSince('2000-01-01').first;
    expect(dayStreak(activeDays(sessions, steps, 8000), today), 4);
    final ach = achievements(sessions: 3, sets: 0, bestSteps: 9000, dayStreakNow: 4, bestWeekSessions: 3, lostKg: 2.5);
    expect(ach.firstWhere((a) => a.id == 'first').done, isTrue);
    expect(ach.firstWhere((a) => a.id == 'kg2').done, isTrue);
    expect(ach.firstWhere((a) => a.id == 'steps10k').done, isFalse);

    final (pe, ex) = (await db.dayExercises('day_upper_a')).first;
    WorkoutLog log(String s, int reps) => WorkoutLog(
        id: '$s$reps', createdAt: 0, updatedAt: 0, deleted: false, sessionId: s, date: '', exerciseId: ex.id,
        setNo: 1, reps: reps, notes: '');
    final full = [for (var i = 0; i < pe.sets; i++) log('a', pe.repsMax!)];
    final full2 = [for (var i = 0; i < pe.sets; i++) log('b', pe.repsMax!)];
    expect(progressionHint(pe, ex, [full, full2]), isNotNull);
    expect(progressionHint(pe, ex, [full]), isNull);
    await db.close();
  });
}
