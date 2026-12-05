// طبقة المزامنة مع Supabase (معطّلة حتى تُدخل بيانات مشروعك في الإعدادات).
// تعمل عبر واجهة REST الرسمية لـ Supabase مباشرة (Auth + PostgREST)،
// فلا تحتاج مكتبات أصلية إضافية.
//
// الخوارزمية: لكل جدول نرفع الصفوف التي تغيرت محليًا بعد آخر رفع،
// ثم نسحب الصفوف التي تغيرت في السحابة بعد آخر سحب، والتعديل الأحدث يفوز.
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/db.dart';

class SyncConfig {
  final String url, anonKey, email, password;
  const SyncConfig(this.url, this.anonKey, this.email, this.password);
  bool get isComplete => url.isNotEmpty && anonKey.isNotEmpty && email.isNotEmpty && password.isNotEmpty;
}

class SyncResult {
  final int pushed, pulled;
  const SyncResult(this.pushed, this.pulled);
}

class SyncException implements Exception {
  final String message;
  SyncException(this.message);
  @override
  String toString() => message;
}

class SyncService {
  final AppDb db;
  final http.Client client;
  SyncService(this.db, {http.Client? client}) : client = client ?? http.Client();

  static const kUrl = 'sync_url', kKey = 'sync_anon_key', kEmail = 'sync_email', kPass = 'sync_password';

  Future<SyncConfig> loadConfig() async => SyncConfig(
        (await db.getSetting(kUrl)) ?? '',
        (await db.getSetting(kKey)) ?? '',
        (await db.getSetting(kEmail)) ?? '',
        (await db.getSetting(kPass)) ?? '',
      );

  Future<void> saveConfig(SyncConfig c) async {
    await db.setSetting(kUrl, c.url.trim().replaceAll(RegExp(r'/+$'), ''));
    await db.setSetting(kKey, c.anonKey.trim());
    await db.setSetting(kEmail, c.email.trim());
    await db.setSetting(kPass, c.password);
  }

  Future<String?> lastSyncText() => db.getSetting('sync_last_at');

  /// تسجيل الدخول بالبريد وكلمة المرور. يرجع (access_token, user_id).
  Future<(String, String)> _signIn(SyncConfig c) async {
    final r = await client.post(
      Uri.parse('${c.url}/auth/v1/token?grant_type=password'),
      headers: {'apikey': c.anonKey, 'Content-Type': 'application/json'},
      body: jsonEncode({'email': c.email, 'password': c.password}),
    );
    if (r.statusCode != 200) {
      throw SyncException('فشل تسجيل الدخول (${r.statusCode}). تأكد من البريد وكلمة المرور ورابط المشروع.');
    }
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return (j['access_token'] as String, (j['user'] as Map<String, dynamic>)['id'] as String);
  }

  Map<String, String> _headers(SyncConfig c, String token) => {
        'apikey': c.anonKey,
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

  Future<SyncResult> syncNow() async {
    final c = await loadConfig();
    if (!c.isComplete) throw SyncException('المزامنة غير مفعّلة: أدخل بيانات Supabase أولًا.');
    final (token, userId) = await _signIn(c);
    var pushed = 0, pulled = 0;
    final startedAt = nowMs();

    for (final table in syncedTables) {
      // ---- رفع ----
      final lastPush = int.tryParse(await db.getSetting('push_$table') ?? '') ?? -1;
      final local = await db.rawRows(table, updatedAfter: lastPush);
      if (local.isNotEmpty) {
        final body = local.map((r) {
          final m = Map<String, Object?>.from(r)..['user_id'] = userId;
          m.remove('photo_ref'); // الصور تبقى على الجهاز
          return m;
        }).toList();
        final r = await client.post(
          Uri.parse('${c.url}/rest/v1/$table?on_conflict=id'),
          headers: {..._headers(c, token), 'Prefer': 'resolution=merge-duplicates,return=minimal'},
          body: jsonEncode(body),
        );
        if (r.statusCode >= 300) {
          throw SyncException('فشل رفع جدول $table (${r.statusCode}): ${r.body}');
        }
        pushed += local.length;
      }

      // ---- سحب ----
      final lastPull = int.tryParse(await db.getSetting('pull_$table') ?? '') ?? -1;
      final r = await client.get(
        Uri.parse('${c.url}/rest/v1/$table?select=*&updated_at=gt.$lastPull&order=updated_at.asc'),
        headers: _headers(c, token),
      );
      if (r.statusCode != 200) {
        throw SyncException('فشل سحب جدول $table (${r.statusCode}): ${r.body}');
      }
      final remote = (jsonDecode(r.body) as List).cast<Map<String, dynamic>>();
      var maxRemote = lastPull;
      for (final row in remote) {
        if (await db.mergeRawRow(table, row)) pulled++;
        final u = (row['updated_at'] as num).toInt();
        if (u > maxRemote) maxRemote = u;
      }
      await db.setSetting('pull_$table', '$maxRemote');
      // كل ما تغير قبل بداية هذه المزامنة صار مرفوعًا.
      await db.setSetting('push_$table', '$startedAt');
    }
    await db.setSetting('sync_last_at', DateTime.now().toIso8601String());
    return SyncResult(pushed, pulled);
  }
}
