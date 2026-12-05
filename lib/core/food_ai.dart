// تقدير سعرات الأكل من صورة عبر Gemini من Google.
// المفتاح يحفظه المستخدم في الإعدادات (جدول settings محلي ولا يدخل في النسخ الاحتياطي أو المزامنة).
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../data/db.dart';

class FoodGuess {
  String name;
  String portion;
  int kcal;
  int protein;
  FoodGuess({required this.name, required this.portion, required this.kcal, required this.protein});
}

class FoodAiResult {
  final List<FoodGuess> items;
  final String note;
  FoodAiResult(this.items, this.note);
}

class FoodAiException implements Exception {
  final String message;
  FoodAiException(this.message);
  @override
  String toString() => message;
}

class FoodAi {
  static const keySetting = 'gemini_key';
  static const modelSetting = 'gemini_model';
  static const defaultModel = 'gemini-flash-latest';
  static const _host = 'generativelanguage.googleapis.com';

  static Future<String?> apiKey(AppDb db) async {
    final k = (await db.getSetting(keySetting))?.trim();
    return (k == null || k.isEmpty) ? null : k;
  }

  static const _prompt = '''
أنت أخصائي تغذية في السعودية. في الصورة وجبة. حدّد كل صنف ظاهر وقدّر كميته بالنظر (حجم الصحن والملعقة واليد إن ظهرت)
ثم قدّر السعرات والبروتين لكل صنف حسب طريقة الطبخ الشائعة في السعودية (الرز بالزيت أو السمن، الخبز، الصلصات).
اكتب أسماء الأصناف بالعربي البسيط (مثل: رز كبسة، دجاج مشوي، سلطة خضار، خبز تميس).
إن لم تكن الصورة أكلًا فأرجع قائمة فارغة واذكر السبب في note.
أرجع JSON فقط بهذا الشكل: {"items":[{"name":"","portion":"مثل: صحن متوسط ~250غ","kcal":0,"protein_g":0}],"note":"ملاحظة قصيرة عن دقة التقدير"}''';

  static Map<String, Object?> _schema() => {
        'type': 'OBJECT',
        'properties': {
          'items': {
            'type': 'ARRAY',
            'items': {
              'type': 'OBJECT',
              'properties': {
                'name': {'type': 'STRING'},
                'portion': {'type': 'STRING'},
                'kcal': {'type': 'INTEGER'},
                'protein_g': {'type': 'INTEGER'},
              },
              'required': ['name', 'portion', 'kcal', 'protein_g'],
            },
          },
          'note': {'type': 'STRING'},
        },
        'required': ['items', 'note'],
      };

  /// يرسل الصورة ويرجع الأصناف المقدّرة.
  static Future<FoodAiResult> analyze(AppDb db, Uint8List jpeg, {http.Client? client}) async {
    final key = await apiKey(db);
    if (key == null) throw FoodAiException('أضف مفتاح Gemini أولًا من: المزيد ← تصوير الأكل.');
    final cl = client ?? http.Client();
    try {
      var model = (await db.getSetting(modelSetting)) ?? defaultModel;
      var res = await _call(cl, key, model, jpeg);
      if (res.statusCode == 404) {
        // الاسم المختصر غير متاح: نختار أحدث نموذج flash متاح لهذا المفتاح ونحفظه.
        final m = await _pickFlashModel(cl, key);
        if (m != null) {
          model = m;
          await db.setSetting(modelSetting, m);
          res = await _call(cl, key, model, jpeg);
        }
      }
      if (res.statusCode == 400 && res.body.contains('API_KEY_INVALID')) {
        throw FoodAiException('المفتاح غير صحيح. انسخه مرة ثانية من aistudio.google.com');
      }
      if (res.statusCode == 429) {
        throw FoodAiException('وصلت حد الاستخدام المجاني مؤقتًا. جرّب بعد دقيقة أو بكرة.');
      }
      if (res.statusCode != 200) {
        throw FoodAiException('الخدمة ردّت بخطأ (${res.statusCode}). جرّب بعد شوي.');
      }
      return parse(res.body);
    } on FoodAiException {
      rethrow;
    } catch (e) {
      throw FoodAiException('تعذّر الاتصال. تأكد من الإنترنت. ($e)');
    } finally {
      if (client == null) cl.close();
    }
  }

  static Future<http.Response> _call(http.Client cl, String key, String model, Uint8List jpeg) => cl
      .post(
        Uri.https(_host, '/v1beta/models/$model:generateContent'),
        headers: {'Content-Type': 'application/json', 'x-goog-api-key': key},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'inline_data': {'mime_type': 'image/jpeg', 'data': base64Encode(jpeg)}
                },
                {'text': _prompt},
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.2,
            'responseMimeType': 'application/json',
            'responseSchema': _schema(),
          },
        }),
      )
      .timeout(const Duration(seconds: 60));

  static Future<String?> _pickFlashModel(http.Client cl, String key) async {
    final r = await cl.get(Uri.https(_host, '/v1beta/models', {'pageSize': '200'}), headers: {'x-goog-api-key': key});
    if (r.statusCode != 200) return null;
    final models = ((jsonDecode(r.body) as Map)['models'] as List? ?? const [])
        .cast<Map>()
        .where((m) =>
            (m['supportedGenerationMethods'] as List? ?? const []).contains('generateContent') &&
            '${m['name']}'.contains('flash') &&
            !'${m['name']}'.contains('image') &&
            !'${m['name']}'.contains('tts') &&
            !'${m['name']}'.contains('live'))
        .map((m) => '${m['name']}'.replaceFirst('models/', ''))
        .toList()
      ..sort();
    return models.isEmpty ? null : models.last;
  }

  /// يقرأ رد Gemini (مفصول لسهولة الاختبار).
  static FoodAiResult parse(String body) {
    final j = jsonDecode(body) as Map;
    final parts = (((j['candidates'] as List?)?.firstOrNull as Map?)?['content'] as Map?)?['parts'] as List?;
    final text = parts?.map((p) => (p as Map)['text'] ?? '').join() ?? '';
    if (text.trim().isEmpty) throw FoodAiException('ما وصل تقدير. جرّب صورة أوضح.');
    var t = text.trim();
    if (t.startsWith('```')) t = t.replaceAll(RegExp(r'^```(json)?|```$'), '').trim();
    final d = jsonDecode(t) as Map;
    int n(Object? v) => v is num ? v.round() : int.tryParse('$v') ?? 0;
    final items = ((d['items'] as List?) ?? const [])
        .cast<Map>()
        .map((m) => FoodGuess(
              name: '${m['name'] ?? ''}'.trim(),
              portion: '${m['portion'] ?? ''}'.trim(),
              kcal: n(m['kcal']).clamp(0, 5000),
              protein: n(m['protein_g']).clamp(0, 300),
            ))
        .where((f) => f.name.isNotEmpty)
        .toList();
    return FoodAiResult(items, '${d['note'] ?? ''}'.trim());
  }
}
