import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/db.dart';
import 'package:gym_app/main.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('التطبيق يفتح بالعربية ومن اليمين لليسار، والتبويبات تعمل', (tester) async {
    final db = AppDb(NativeDatabase.memory());
    await tester.pumpWidget(GymApp(db: db));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    expect(find.text('تمرين اليوم'), findsWidgets);
    final dir = Directionality.of(tester.element(find.byType(NavigationBar)));
    expect(dir, TextDirection.rtl);
    expect(find.textContaining('الأسبوع 1 من 8'), findsOneWidget);

    for (final tab in ['الأكل', 'الوزن', 'الحركات', 'المزيد']) {
      await tester.tap(find.text(tab).last);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
    }
    expect(find.textContaining('بياناتي وأرقامي'), findsOneWidget);
    expect(find.textContaining('غير مفعّلة'), findsOneWidget);

    await tester.tap(find.text('الحركات').last);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    expect(find.textContaining('حركة بأدواتك فقط'), findsOneWidget);
    expect(find.text('مقابض بوش أب'), findsWidgets);

    // نغلق القاعدة خارج منطقة الاختبار الوهمية للوقت
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
