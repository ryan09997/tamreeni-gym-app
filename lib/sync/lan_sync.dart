// ربط الجوال والكمبيوتر بدون حسابات: على نفس الواي فاي.
// جهاز يعرض رمزًا قصيرًا (آخر رقم من عنوانه + رقم سري)، والثاني يكتبه،
// فيتبادلان كل البيانات في الاتجاهين والأحدث يفوز (نفس منطق النسخة الاحتياطية).
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../data/backup.dart';
import '../data/db.dart';

const lanPort = 47321;

class LanSyncException implements Exception {
  final String message;
  LanSyncException(this.message);
  @override
  String toString() => message;
}

/// عنوان الجهاز على الشبكة المحلية (أول عنوان خاص IPv4).
Future<String?> localIp() async {
  final list = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
  bool private(String a) =>
      a.startsWith('192.168.') || a.startsWith('10.') || RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(a);
  // نفضّل واجهة الواي فاي
  list.sort((a, b) {
    int score(NetworkInterface n) {
      final s = n.name.toLowerCase();
      return (s.contains('wlan') || s.contains('wi-fi') || s.contains('wifi') || s.contains('en0')) ? 0 : 1;
    }

    return score(a).compareTo(score(b));
  });
  for (final n in list) {
    for (final a in n.addresses) {
      if (private(a.address)) return a.address;
    }
  }
  return null;
}

/// يحوّل الرمز إلى عنوان ورقم سري. الرمز: "105-4821" أو "192.168.1.105-4821".
(String ip, String pin)? parseCode(String code, String? myIp) {
  final c = code.trim().replaceAll(' ', '').replaceAll('–', '-');
  final m = RegExp(r'^((?:\d{1,3}\.){3})?(\d{1,3})-(\d{4})$').firstMatch(c);
  if (m == null) return null;
  final prefix = m.group(1) ?? myIp?.substring(0, myIp.lastIndexOf('.') + 1);
  if (prefix == null) return null;
  return ('$prefix${m.group(2)}', m.group(3)!);
}

/// الجهاز اللي يعرض الرمز وينتظر.
class LanHost {
  final AppDb db;
  HttpServer? _server;
  late final String pin = (1000 + Random.secure().nextInt(9000)).toString();
  String? ip;
  final _done = StreamController<int>.broadcast();
  Stream<int> get onSynced => _done.stream;

  LanHost(this.db);

  String get code => ip == null ? '' : '${ip!.split('.').last}-$pin';

  Future<void> start() async {
    ip = await localIp();
    if (ip == null) throw LanSyncException('ما لقيت شبكة واي فاي. تأكد إن الجهاز متصل.');
    _server = await HttpServer.bind(InternetAddress.anyIPv4, lanPort, shared: true);
    _server!.listen(_handle, onError: (_) {});
  }

  Future<void> _handle(HttpRequest req) async {
    try {
      if (req.method != 'POST' || req.uri.path != '/sync' || req.headers.value('x-pin') != pin) {
        req.response.statusCode = HttpStatus.forbidden;
        await req.response.close();
        return;
      }
      final body = await utf8.decoder.bind(req).join();
      final n = await importJson(db, body);
      final mine = await exportJson(db);
      req.response.headers.contentType = ContentType.json;
      req.response.write(mine);
      await req.response.close();
      _done.add(n);
    } catch (_) {
      req.response.statusCode = HttpStatus.internalServerError;
      await req.response.close();
    }
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    await _done.close();
  }
}

/// الجهاز اللي يكتب الرمز: يرسل بياناته ويستقبل بيانات الآخر.
/// يرجع (عدد ما وصل الآخر، عدد ما وصلني).
Future<int> lanJoin(AppDb db, String code) async {
  final myIp = await localIp();
  final target = parseCode(code, myIp);
  if (target == null) throw LanSyncException('الرمز غير صحيح. اكتبه مثل: 105-4821');
  final (ip, pin) = target;
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 6)
    ..findProxy = ((_) => 'DIRECT'); // الشبكة المنزلية مباشرة بلا بروكسي
  try {
    final req = await client.post(ip, lanPort, '/sync');
    req.headers.set('x-pin', pin);
    req.headers.contentType = ContentType.json;
    req.add(utf8.encode(await exportJson(db)));
    final res = await req.close().timeout(const Duration(seconds: 40));
    final body = await utf8.decoder.bind(res).join();
    if (res.statusCode == HttpStatus.forbidden) throw LanSyncException('الرقم السري غلط. تأكد من الرمز.');
    if (res.statusCode != HttpStatus.ok) throw LanSyncException('الجهاز الثاني رد بخطأ (${res.statusCode}).');
    return await importJson(db, body);
  } on SocketException {
    throw LanSyncException('ما قدرت أوصل للجهاز الثاني. تأكد إن الاثنين على نفس الواي فاي وإن شاشة الرمز مفتوحة.');
  } on TimeoutException {
    throw LanSyncException('انتهى الوقت. جرّب مرة ثانية.');
  } finally {
    client.close(force: true);
  }
}
