// التقاط الأخطاء: بدل المربع الرصاصي نعرض رسالة واضحة، ونحفظ آخر الأخطاء في ملف
// يمكن عرضه ومشاركته من شاشة "المزيد".
import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ErrorLog {
  static final List<String> entries = [];
  static File? _file;

  static Future<void> init() async {
    try {
      final dir = await getApplicationSupportDirectory();
      _file = File(p.join(dir.path, 'error_log.txt'));
      if (await _file!.exists()) {
        final lines = (await _file!.readAsString()).split('\n---\n').where((e) => e.trim().isNotEmpty);
        entries.addAll(lines.toList().reversed.take(30).toList().reversed);
      }
    } catch (_) {}
  }

  static void add(Object error, StackTrace? stack, {String where = ''}) {
    final text = '${DateTime.now().toIso8601String()} $where\n$error\n${(stack ?? StackTrace.empty).toString().split('\n').take(12).join('\n')}';
    entries.add(text);
    if (entries.length > 30) entries.removeAt(0);
    debugPrint(text);
    final f = _file;
    if (f != null) {
      f.writeAsString(entries.join('\n---\n')).catchError((_) => f);
    }
  }

  static Future<void> clear() async {
    entries.clear();
    try {
      await _file?.writeAsString('');
    } catch (_) {}
  }
}

void installErrorHandlers() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (!details.exceptionAsString().contains('overflowed')) {
      ErrorLog.add(details.exception, details.stack, where: details.context?.toDescription() ?? '');
    }
    previous?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    ErrorLog.add(error, stack, where: 'async');
    return true;
  };
  ErrorWidget.builder = (details) => _FriendlyError(details: details);
}

class _FriendlyError extends StatelessWidget {
  final FlutterErrorDetails details;
  const _FriendlyError({required this.details});

  @override
  Widget build(BuildContext context) {
    final text = details.exceptionAsString().split('\n').take(4).join('\n');
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8E8DC),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('تعذّر عرض هذا الجزء',
                style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF94502C), fontSize: 14)),
            const SizedBox(height: 4),
            Text(text,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 11, color: Color(0xFF94502C))),
            const SizedBox(height: 4),
            const Text('صوّر هذه الرسالة وأرسلها، أو افتح المزيد ← سجل الأخطاء.',
                style: TextStyle(fontSize: 11, color: Color(0xFF94502C))),
          ],
        ),
      ),
    );
  }
}

/// تشغيل التطبيق داخل منطقة تلتقط الأخطاء غير المتوقعة.
void runGuarded(Future<void> Function() body) {
  runZonedGuarded(body, (e, s) => ErrorLog.add(e, s, where: 'zone'));
}
