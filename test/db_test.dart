import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/backup.dart';
import 'package:gym_app/data/db.dart';

AppDb memDb() => AppDb(NativeDatabase.memory());

void main() {
  test('البيانات الأولية: الحركات والخطة المنزلية بلا دمبل', () async {
    final db = memDb();
    final ex = await db.select(db.exercises).get();
    expect(ex.length, 74);
    expect(ex.every((e) => e.animKey.isNotEmpty && e.steps.isNotEmpty), isTrue);
    expect(ex.every((e) => ['push_up_handles', 'jump_rope', 'pull_up_bar', 'bodyweight'].contains(e.equipment)), isTrue);
    expect(ex.any((e) => e.name.contains('دمبل')), isFalse);
    final days = await db.activePlanDays();
    expect(days.map((d) => d.title).toList(), ['علوي A', 'سفلي A + جذع', 'علوي B', 'سفلي B + حبل']);
    final upperA = await db.dayExercises('day_upper_a');
    expect(upperA.length, 6);
    expect(upperA.first.$2.name, 'بوش أب على المقابض');
    final p = await db.profile();
    expect(p.heightCm, 174);
    expect(p.startWeightKg, 95);
    expect(p.goalCalories, 2100);
    expect(p.weeklyBudgetKcal, 14700);
    await db.close();
  });

  test('تسجيل المجموعات وعرض المرة السابقة', () async {
    final db = memDb();
    final s1 = await db.sessionFor('2026-12-06', 'day_upper_a');
    await db.addLog(sessionId: s1.id, date: '2026-12-06', exerciseId: 'ex_pushup_handles', setNo: 1, reps: 8);
    await db.addLog(sessionId: s1.id, date: '2026-12-06', exerciseId: 'ex_pushup_handles', setNo: 2, reps: 7);
    expect((await db.sessionFor('2026-12-06', 'day_upper_a')).id, s1.id);
    final prev = await db.lastPerformance('ex_pushup_handles', '2026-12-13');
    expect(prev.map((l) => l.reps).toList(), [8, 7]);
    expect(await db.lastPerformance('ex_pushup_handles', '2026-12-06'), isEmpty);
    await db.close();
  });

  test('الأكل: صف واحد لكل يوم ويُحدَّث', () async {
    final db = memDb();
    await db.saveNutrition('2026-12-06', 1800, 90, 'normal', '');
    await db.saveNutrition('2026-12-06', 2100, 110, 'big', 'عزيمة');
    final rows = await db.select(db.dailyNutrition).get();
    expect(rows.length, 1);
    expect(rows.single.calories, 2100);
    expect(rows.single.dayType, 'big');
    await db.close();
  });

  test('الدمج: التعديل الأحدث يفوز', () async {
    final db = memDb();
    await db.saveNutrition('2026-12-06', 1800, 90, 'normal', '');
    final row = (await db.rawRows('daily_nutrition')).single;
    final older = {...row, 'calories': 999, 'updated_at': (row['updated_at'] as int) - 1000};
    expect(await db.mergeRawRow('daily_nutrition', older), isFalse);
    final newer = {...row, 'calories': 2222, 'updated_at': (row['updated_at'] as int) + 1000, 'deleted': false};
    expect(await db.mergeRawRow('daily_nutrition', newer), isTrue);
    expect((await db.nutritionFor('2026-12-06'))!.calories, 2222);
    await db.close();
  });

  test('النسخة الاحتياطية: تصدير ثم استيراد في قاعدة جديدة', () async {
    final a = memDb();
    await a.saveNutrition('2026-12-06', 2000, 120, 'normal', '');
    await a.addMeasurement('2026-12-06', 95, 104);
    final json = await exportJson(a);
    final b = memDb();
    final n = await importJson(b, json);
    expect(n, greaterThanOrEqualTo(2));
    expect((await b.nutritionFor('2026-12-06'))!.proteinG, 120);
    expect((await b.select(b.bodyMeasurements).get()).single.waistCm, 104);
    await expectLater(importJson(b, '{"x":1}'), throwsFormatException);
    final csv = await exportCsv(a, 'daily_nutrition');
    expect(csv.split('\n').length, 2);
    await a.close();
    await b.close();
  });
}
