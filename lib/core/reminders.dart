// تذكيرات يومية محلية (أندرويد): التمرين، الماء، المشي بعد الأكل.
// الإعداد يُحفظ في AppSettings بالمفتاح reminders = "workout:18:30,water,walk"
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/db.dart';
import 'errors.dart';

class ReminderSettings {
  bool workout, water, walk;
  int hour, minute;
  ReminderSettings({this.workout = false, this.water = false, this.walk = false, this.hour = 18, this.minute = 30});

  String encode() => [
        if (workout) 'workout:$hour:$minute',
        if (water) 'water',
        if (walk) 'walk',
        if (!workout) 'time:$hour:$minute',
      ].join(',');

  static ReminderSettings decode(String? s) {
    final r = ReminderSettings();
    for (final part in (s ?? '').split(',')) {
      final p = part.split(':');
      if (p.first == 'workout' || p.first == 'time') {
        if (p.first == 'workout') r.workout = true;
        if (p.length == 3) {
          r.hour = int.tryParse(p[1]) ?? 18;
          r.minute = int.tryParse(p[2]) ?? 30;
        }
      }
      if (p.first == 'water') r.water = true;
      if (p.first == 'walk') r.walk = true;
    }
    return r;
  }
}

class Reminders {
  static final _n = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static bool get supported => Platform.isAndroid;

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Riyadh'));
    }
    await _n.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    _ready = true;
  }

  static Future<ReminderSettings> load(AppDb db) async => ReminderSettings.decode(await db.getSetting('reminders'));

  /// يحفظ الإعداد ويعيد جدولة التذكيرات.
  static Future<bool> apply(AppDb db, ReminderSettings r) async {
    await db.setSetting('reminders', r.encode());
    if (!supported) return false;
    try {
      await _init();
      if (r.workout || r.water || r.walk) await Permission.notification.request();
      await _n.cancelAll();
      const details = NotificationDetails(
        android: AndroidNotificationDetails('tamreeni_daily', 'تذكيرات تمريني',
            channelDescription: 'تذكير التمرين والماء والمشي', importance: Importance.defaultImportance),
      );
      Future<void> daily(int id, int h, int m, String title, String body) => _n.zonedSchedule(
            id,
            title,
            body,
            _next(h, m),
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
          );
      if (r.workout) await daily(1, r.hour, r.minute, 'وقت التمرين 💪', 'افتح تمريني وابدأ جلسة اليوم، ولو 15 دقيقة.');
      if (r.water) {
        for (final (i, h) in [10, 13, 16, 19].indexed) {
          await daily(10 + i, h, 0, 'اشرب ماء 💧', 'كوب ماء الحين يقربك من 2.5 لتر اليوم.');
        }
      }
      if (r.walk) {
        await daily(20, 14, 30, 'مشي بعد الغداء 🚶', '10 دقائق مشي بعد الأكل تساعد على الهضم والسكر.');
        await daily(21, 21, 0, 'مشي بعد العشاء 🚶', 'كمّل خطواتك اليوم بمشية قصيرة.');
      }
      return true;
    } catch (e, s) {
      ErrorLog.add(e, s, where: 'reminders');
      return false;
    }
  }

  static tz.TZDateTime _next(int h, int m) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (t.isBefore(now)) t = t.add(const Duration(days: 1));
    return t;
  }
}
