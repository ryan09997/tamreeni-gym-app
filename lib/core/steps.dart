// قراءة الخطوات من Health Connect (أندرويد). على ويندوز: إدخال يدوي أو مزامنة من الجوال.
// في أندرويد 14 فأحدث، Health Connect يحسب خطوات الجوال نفسه بمجرد منح صلاحية القراءة.
import 'dart:io';

import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/db.dart';
import '../logic/dates.dart';
import 'errors.dart';

enum StepsStatus { unsupported, needsInstall, needsPermission, ready }

class StepsService {
  static final _h = Health();
  static bool _configured = false;

  static bool get supported => Platform.isAndroid;

  static Future<void> _cfg() async {
    if (_configured) return;
    await _h.configure();
    _configured = true;
  }

  static Future<StepsStatus> status() async {
    if (!supported) return StepsStatus.unsupported;
    try {
      await _cfg();
      if (!await _h.isHealthConnectAvailable()) return StepsStatus.needsInstall;
      final ok = await _h.hasPermissions([HealthDataType.STEPS], permissions: [HealthDataAccess.READ]);
      return ok == true ? StepsStatus.ready : StepsStatus.needsPermission;
    } catch (e, s) {
      ErrorLog.add(e, s, where: 'steps.status');
      return StepsStatus.unsupported;
    }
  }

  static Future<void> installHealthConnect() => _h.installHealthConnect();

  static Future<bool> connect() async {
    if (!supported) return false;
    try {
      await _cfg();
      await Permission.activityRecognition.request();
      return await _h.requestAuthorization([HealthDataType.STEPS], permissions: [HealthDataAccess.READ]);
    } catch (e, s) {
      ErrorLog.add(e, s, where: 'steps.connect');
      return false;
    }
  }

  /// يقرأ خطوات آخر [days] أيام ويحفظها. يرجع خطوات اليوم أو null.
  static Future<int?> sync(AppDb db, {int days = 7}) async {
    if (!supported) return null;
    try {
      await _cfg();
      if (await status() != StepsStatus.ready) return null;
      final now = DateTime.now();
      int? today;
      for (var i = 0; i < days; i++) {
        final d = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
        final end = i == 0 ? now : d.add(const Duration(days: 1));
        final n = await _h.getTotalStepsInInterval(d, end);
        if (n != null) {
          await db.saveSteps(ymd(d), n, 'health_connect');
          if (i == 0) today = n;
        }
      }
      return today;
    } catch (e, s) {
      ErrorLog.add(e, s, where: 'steps.sync');
      return null;
    }
  }
}
