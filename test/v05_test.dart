import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/food_ai.dart';
import 'package:gym_app/core/video.dart';
import 'package:gym_app/data/db.dart';

void main() {
  test('يقرأ رد Gemini بصيغة JSON', () {
    final inner = jsonEncode({
      'items': [
        {'name': 'رز كبسة', 'portion': 'صحن ~300غ', 'kcal': 520, 'protein_g': 9},
        {'name': 'دجاج', 'portion': 'ربع', 'kcal': '310', 'protein_g': 34.6},
        {'name': '', 'portion': '', 'kcal': 1, 'protein_g': 1},
      ],
      'note': 'تقدير',
    });
    final body = jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': '```json\n$inner\n```'}
            ]
          }
        }
      ]
    });
    final r = FoodAi.parse(body);
    expect(r.items.length, 2);
    expect(r.items[1].kcal, 310);
    expect(r.items[1].protein, 35);
    expect(r.note, 'تقدير');
  });

  test('رد فارغ يعطي رسالة واضحة', () {
    expect(() => FoodAi.parse(jsonEncode({'candidates': []})), throwsA(isA<FoodAiException>()));
  });

  test('رابط الفيديو: بحث يوتيوب أو رابط المستخدم', () async {
    final db = AppDb(NativeDatabase.memory());
    final all = await db.allExercises();
    final bridge = all.firstWhere((e) => e.id == 'ex_sl_bridge');
    expect(videoQueryFor(bridge), contains('single leg glute bridge'));
    expect(videoUriFor(bridge).host, 'www.youtube.com');
    for (final e in all) {
      expect(videoQueryFor(e).trim(), isNotEmpty);
    }
    await db.setVideoUrl('ex_squat', 'https://youtu.be/abc');
    final sq = (await db.allExercises()).firstWhere((e) => e.id == 'ex_squat');
    expect(videoUriFor(sq).toString(), 'https://youtu.be/abc');
    await db.close();
  });
}
