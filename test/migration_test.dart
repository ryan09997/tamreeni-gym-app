import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/db.dart';

void main() {
  test('الترقية من v0.2: البيانات تبقى والحركات الجديدة تُضاف', () async {
    final tmp = File('${Directory.systemTemp.createTempSync().path}/db.sqlite');
    File('test/fixtures/v02.sqlite').copySync(tmp.path);
    final db = AppDb(NativeDatabase(tmp));
    final ex = await db.allExercises();
    expect(ex.length, 74);
    expect(ex.every((e) => e.animKey.isNotEmpty), isTrue);
    expect((await db.lastPerformance('ex_pushup_handles', '2026-12-08')).single.reps, 9);
    expect((await db.nutritionFor('2026-12-01'))!.calories, 1900);
    await db.setPain('wrist', null);
    expect((await db.watchActivePain().first).length, 1);
    expect((await db.dayExercises('day_upper_a')).length, 6);
    await db.close();
  });
}
