// يولّد لقطات للشاشات للمراجعة البصرية (ليس اختبارًا وظيفيًا).
// التشغيل: flutter test --update-goldens tool/screenshots_test.dart
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/sound.dart';
import 'package:gym_app/data/db.dart';
import 'package:gym_app/logic/dates.dart';
import 'package:gym_app/main.dart';

Future<void> loadFonts() async {
  final arabic = FontLoader('IBMPlexSansArabic');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    arabic.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$w.ttf'));
  }
  await arabic.load();
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter';
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
  await icons.load();
}

Future<void> seedDemo(AppDb db) async {
  final now = DateTime.now();
  final start = now.subtract(const Duration(days: 9));
  await db.saveProfile(UserProfileCompanion(startDate: Value(ymd(start))));
  final ws = weekStartSunday(now);
  final kcal = [2050, 2600, 1500, 2100, 1900, 2200, 2000];
  final prot = [105, 98, 80, 120, 110, 115, 100];
  for (var i = 0; i < 7; i++) {
    final d = ws.add(Duration(days: i));
    if (d.isAfter(now)) break;
    await db.saveNutrition(ymd(d), kcal[i], prot[i], i == 1 ? 'big' : (i == 2 ? 'low' : 'normal'), '');
  }
  final w = [95.0, 94.8, 95.1, 94.6, 94.4, 94.7, 94.2, 94.0, 94.3, 93.9];
  for (var i = 0; i < w.length; i++) {
    await db.addMeasurement(ymd(start.add(Duration(days: i))), w[i], i == 0 ? 104 : null);
  }
  // جلسة سابقة لعرض "المرة السابقة"
  final days = await db.activePlanDays();
  final today = days.where((d) => d.weekday == now.weekday).firstOrNull ?? days.first;
  final prev = await db.sessionFor(ymd(now.subtract(const Duration(days: 7))), today.id);
  final items = await db.dayExercises(today.id);
  for (final (pe, ex) in items.take(3)) {
    for (var s = 1; s <= 2; s++) {
      await db.addLog(
          sessionId: prev.id,
          date: prev.date,
          exerciseId: ex.id,
          setNo: s,
          reps: pe.seconds == null ? 7 : null,
          seconds: pe.seconds != null ? 25 : null);
    }
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('لقطات ${mode.name}', (tester) async {
      await tester.runAsync(loadFonts);
      Sound.enabled = false;
      tester.view.physicalSize = const Size(412 * 2.5, 915 * 2.5);
      tester.view.devicePixelRatio = 2.5;
      final db = AppDb(NativeDatabase.memory());
      await tester.runAsync(() => seedDemo(db));
      await tester.pumpWidget(GymApp(db: db, themeMode: mode));
      Future<void> settle() async {
        for (var i = 0; i < 4; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await settle();
      final tabs = ['تمرين اليوم', 'الأكل', 'جسمي', 'الحركات', 'المزيد'];
      for (final (i, tab) in tabs.indexed) {
        await tester.tap(find.text(tab).last);
        await settle();
        await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_${i + 1}.png'));
      }
      // تمرين اليوم: علوي A مع وضع ألم الرسغ
      await tester.tap(find.text('تمرين اليوم').last);
      await settle();
      await tester.tap(find.textContaining('علوي A').first);
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_6_day.png'));
      await tester.runAsync(() => db.setPain('wrist', null));
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_7_pain.png'));
      // وضع الجلسة
      await tester.tap(find.text('ابدأ التمرين'));
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_8_session.png'));
      await tester.tap(find.textContaining('تمّت').first);
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_9_rest.png'));
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.pop();
      await settle();
      // الإحماء
      await tester.ensureVisible(find.textContaining('إحماء موجّه'));
      await tester.tap(find.textContaining('إحماء موجّه'));
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_10_warmup.png'));
      nav.pop();
      await settle();
      // محرر الخطة
      await tester.scrollUntilVisible(find.text('جدولي'), 200, scrollable: find.byType(Scrollable).hitTestable().first);
      await tester.tap(find.text('جدولي'));
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_11_editor.png'));
      nav.pop();
      await settle();
      // الحركات: خريطة الجسم والأهداف ثم الشرح
      await tester.tap(find.text('الحركات').last);
      await settle();
      await tester.tap(find.text('اختر من الجسم'));
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_13_map.png'));
      await tester.tap(find.text('اختر من الجسم'));
      await tester.tap(find.text('بطن وجذع').first);
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_14_goal.png'));
      await tester.tap(find.text('بلانك').first);
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_12_sheet.png'));
      nav.pop();
      await settle();
      await tester.tap(find.text('تمرين اليوم').last);
      await settle();
      await tester.scrollUntilVisible(find.text('مؤقت HIIT'), 200, scrollable: find.byType(Scrollable).hitTestable().first);
      await tester.tap(find.text('مؤقت HIIT'));
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_15_hiit.png'));
      nav.pop();
      await settle();
      await tester.tap(find.text('الأكل').last);
      await settle();
      await tester.scrollUntilVisible(find.text('اختر من الأكلات السعودية'), 200, scrollable: find.byType(Scrollable).hitTestable().first);
      await tester.tap(find.text('اختر من الأكلات السعودية'));
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_16_foods.png'));
      nav.pop();
      await settle();
      await tester.ensureVisible(find.text('صوّر أكلك واحسب السعرات'));
      await settle();
      await tester.tap(find.text('صوّر أكلك واحسب السعرات'));
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_18_photo_key.png'));
      nav.pop();
      await settle();
      await tester.scrollUntilVisible(find.textContaining('صدر دجاج مشوي +'), 200, scrollable: find.byType(Scrollable).hitTestable().first);
      await tester.tap(find.textContaining('صدر دجاج مشوي +'));
      await settle();
      await expectLater(find.byType(GymApp), matchesGoldenFile('shots/${mode.name}_17_food_added.png'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
