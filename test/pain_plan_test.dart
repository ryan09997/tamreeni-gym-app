import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/db.dart';
import 'package:gym_app/logic/pain.dart';

AppDb memDb() => AppDb(NativeDatabase.memory());

void main() {
  test('ألم الرسغ يبدّل حركات الدفع ولا يغيّر الخطة الأصلية', () async {
    final db = memDb();
    final all = {for (final e in await db.allExercises()) e.id: e};
    final day = await db.dayExercises('day_upper_a');
    final normal = resolveDay(day, {}, all);
    expect(normal.any((r) => r.replaced || r.skipped), isFalse);
    final hurt = resolveDay(day, {'wrist'}, all);
    expect(hurt.any((r) => r.replaced || r.skipped), isTrue);
    for (final r in hurt.where((r) => r.replaced)) {
      expect(splitCsv(r.shown!.stress).contains('wrist'), isFalse);
      expect(r.reason, contains('الرسغ'));
    }
    // الخطة نفسها لم تتغير
    expect((await db.dayExercises('day_upper_a')).map((e) => e.$2.id), day.map((e) => e.$2.id));
    await db.close();
  });

  test('تفعيل الألم وإلغاؤه', () async {
    final db = memDb();
    await db.setPain('knee', null);
    expect((await db.watchActivePain().first).map((p) => p.region), ['knee']);
    await db.setPain('knee', '2000-01-01'); // تاريخ منتهٍ
    expect(await db.watchActivePain().first, isEmpty);
    await db.setPain('wrist', null);
    await db.clearPain('wrist');
    expect(await db.watchActivePain().first, isEmpty);
    await db.close();
  });

  test('تعديل الخطة: إضافة وحذف وترتيب وإرجاع الأصل', () async {
    final db = memDb();
    final before = await db.dayExercises('day_upper_a');
    await db.addPlanExercise('day_upper_a', 'ex_bird_dog');
    var now = await db.dayExercises('day_upper_a');
    expect(now.length, before.length + 1);
    expect(now.last.$2.id, 'ex_bird_dog');
    await db.removePlanExercise(now.first.$1.id);
    now = await db.dayExercises('day_upper_a');
    expect(now.length, before.length);
    final ids = now.map((e) => e.$1.id).toList().reversed.toList();
    await db.reorderPlanExercises(ids);
    now = await db.dayExercises('day_upper_a');
    expect(now.map((e) => e.$1.id).toList(), ids);
    final custom = await db.addCustomExercise(
        name: 'حركتي', equipment: 'bodyweight', muscle: 'جذع', cues: '', animKey: 'plank', timed: true, stress: ['wrist']);
    expect((await db.exerciseById(custom))!.isCustom, isTrue);
    await db.resetPlan();
    now = await db.dayExercises('day_upper_a');
    expect(now.map((e) => e.$2.id).toList(), before.map((e) => e.$2.id).toList());
    await db.close();
  });
}
