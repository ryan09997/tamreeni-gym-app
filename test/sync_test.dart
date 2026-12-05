// يحاكي خادم Supabase في الذاكرة ليختبر منطق المزامنة بين جهازين.
// هذا لا يثبت العمل مع Supabase الحقيقي، بل منطق الرفع والسحب والدمج.
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/db.dart';
import 'package:gym_app/sync/sync_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakeSupabase {
  final Map<String, Map<String, Map<String, dynamic>>> tables = {};
  int requests = 0;

  http.Client client() => MockClient((req) async {
        requests++;
        if (req.headers['apikey'] != 'anon') return http.Response('no key', 401);
        final path = req.url.path;
        if (path == '/auth/v1/token') {
          final b = jsonDecode(req.body);
          if (b['password'] != 'secret') return http.Response('bad', 400);
          return http.Response(jsonEncode({'access_token': 'tok', 'user': {'id': 'u1'}}), 200);
        }
        if (req.headers['Authorization'] != 'Bearer tok') return http.Response('unauth', 401);
        final table = path.replaceFirst('/rest/v1/', '');
        final t = tables.putIfAbsent(table, () => {});
        if (req.method == 'POST') {
          for (final r in (jsonDecode(req.body) as List).cast<Map<String, dynamic>>()) {
            expect(r['user_id'], 'u1');
            t[r['id'] as String] = r;
          }
          return http.Response('', 201);
        }
        final gt = int.parse(req.url.queryParameters['updated_at']!.replaceFirst('gt.', ''));
        final rows = t.values.where((r) => (r['updated_at'] as num) > gt).toList()
          ..sort((a, b) => (a['updated_at'] as num).compareTo(b['updated_at'] as num));
        return http.Response(jsonEncode(rows), 200, headers: {'content-type': 'application/json; charset=utf-8'});
      });
}

void main() {
  test('المزامنة معطلة بلا إعداد', () async {
    final db = AppDb(NativeDatabase.memory());
    await expectLater(SyncService(db).syncNow(), throwsA(isA<SyncException>()));
    await db.close();
  });

  test('جهازان يتبادلان البيانات عبر الخادم، والأحدث يفوز', () async {
    final server = FakeSupabase();
    final phone = AppDb(NativeDatabase.memory());
    final pc = AppDb(NativeDatabase.memory());
    const cfg = SyncConfig('https://demo.supabase.co', 'anon', 'me@example.com', 'secret');
    final sPhone = SyncService(phone, client: server.client());
    final sPc = SyncService(pc, client: server.client());
    await sPhone.saveConfig(cfg);
    await sPc.saveConfig(cfg);

    await phone.saveNutrition('2026-12-06', 1900, 100, 'normal', 'من الجوال');
    await phone.addMeasurement('2026-12-06', 95.0, null);
    final r1 = await sPhone.syncNow();
    expect(r1.pushed, greaterThan(0));
    expect(server.tables['daily_nutrition']!.length, 1);

    await sPc.syncNow();
    expect((await pc.nutritionFor('2026-12-06'))!.note, 'من الجوال');
    expect((await pc.select(pc.bodyMeasurements).get()).single.weightKg, 95.0);

    // تعديل على الكمبيوتر لاحقًا يصل للجوال
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await pc.saveNutrition('2026-12-06', 2050, 130, 'normal', 'عدّلته من الكمبيوتر');
    await sPc.syncNow();
    await sPhone.syncNow();
    expect((await phone.nutritionFor('2026-12-06'))!.calories, 2050);

    // مزامنة ثانية بلا تغييرات لا ترفع شيئًا
    final r2 = await sPhone.syncNow();
    expect(r2.pushed, 0);

    await phone.close();
    await pc.close();
  });

  test('كلمة مرور خاطئة تعطي رسالة واضحة', () async {
    final server = FakeSupabase();
    final db = AppDb(NativeDatabase.memory());
    final s = SyncService(db, client: server.client());
    await s.saveConfig(const SyncConfig('https://demo.supabase.co', 'anon', 'me@example.com', 'wrong'));
    await expectLater(s.syncNow(), throwsA(isA<SyncException>()));
    await db.close();
  });
}
