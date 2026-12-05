// نسخ احتياطي: تصدير كل الجداول إلى JSON واستيرادها (الأحدث يفوز).
import 'dart:convert';

import 'db.dart';

Future<String> exportJson(AppDb db) async {
  final tables = <String, Object?>{};
  for (final t in syncedTables) {
    tables[t] = await db.rawRows(t);
  }
  return const JsonEncoder.withIndent(' ').convert({
    'app': 'gym_app',
    'format': 1,
    'exported_at': DateTime.now().toIso8601String(),
    'tables': tables,
  });
}

/// يرجع عدد الصفوف التي كُتبت.
Future<int> importJson(AppDb db, String text) async {
  final j = jsonDecode(text);
  if (j is! Map || j['app'] != 'gym_app' || j['tables'] is! Map) {
    throw const FormatException('هذا الملف ليس نسخة احتياطية من التطبيق');
  }
  var n = 0;
  await db.transaction(() async {
    for (final t in syncedTables) {
      final rows = (j['tables'] as Map)[t];
      if (rows is! List) continue;
      for (final r in rows) {
        if (await db.mergeRawRow(t, Map<String, Object?>.from(r as Map))) n++;
      }
    }
  });
  return n;
}

/// CSV مبسط لجدول واحد (للفتح في Excel).
Future<String> exportCsv(AppDb db, String table) async {
  final rows = await db.rawRows(table);
  if (rows.isEmpty) return '';
  final cols = rows.first.keys.toList();
  String esc(Object? v) {
    final s = v?.toString() ?? '';
    return s.contains(RegExp(r'[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }
  return [cols.join(','), ...rows.map((r) => cols.map((c) => esc(r[c])).join(','))].join('\n');
}
