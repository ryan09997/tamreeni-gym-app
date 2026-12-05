// الحسابات من الخطة 1.2 (القسمان 7 و8). كلها دوال صافية وقابلة للاختبار.
import 'dart:math' as math;

import 'dates.dart';

/// معادلة Mifflin-St Jeor.
double bmr({required double weightKg, required double heightCm, required int age, required bool male}) =>
    10 * weightKg + 6.25 * heightCm - 5 * age + (male ? 5 : -161);

double tdee(double bmr, double activityFactor) => bmr * activityFactor;

double bmi(double weightKg, double heightCm) => weightKg / math.pow(heightCm / 100, 2);

/// رقم الأسبوع في الخطة (1 = أول أسبوع). قبل البداية يرجع 1.
int planWeek(DateTime startDate, DateTime today) {
  final days = dateOnly(today).difference(dateOnly(startDate)).inDays;
  if (days < 0) return 1;
  return days ~/ 7 + 1;
}

/// هدف البروتين التدريجي: 100غ (أسبوع 1–2)، 125غ (3–4)، ثم الهدف الكامل.
int proteinTargetForWeek(int week, int fullTarget) {
  if (week <= 2) return math.min(100, fullTarget);
  if (week <= 4) return math.min(125, fullTarget);
  return fullTarget;
}

/// الحد الأدنى اليومي للبروتين: 90غ في الأسبوعين 1–2، ثم القيمة المحفوظة (110غ).
int minProteinForWeek(int week, int minProtein) => week <= 2 ? math.min(90, minProtein) : minProtein;

/// هدف الخطوات: 6000 ثم 7000 ثم 8000 من الأسبوع 5.
int stepsTargetForWeek(int week) => week <= 2 ? 6000 : (week <= 4 ? 7000 : 8000);

/// عدد المجموعات حسب مرحلة التدرج (القسم 7). الدورة 8 أسابيع ثم تتكرر.
int setsForWeek(int baseSets, int week, {bool isRope = false}) {
  final w = ((week - 1) % 8) + 1;
  if (isRope) {
    if (w <= 2) return 6;
    if (w == 7) return 4;
    return 8;
  }
  if (w <= 2) return math.min(baseSets, 2);
  if (w == 7) return math.max(1, (baseSets / 2).ceil());
  return baseSets;
}

/// ثواني حبل القفز حسب الأسبوع: 30، ثم 40 من الأسبوع 5.
int ropeSecondsForWeek(int week) {
  final w = ((week - 1) % 8) + 1;
  return (w >= 5 && w <= 6) || w == 8 ? 40 : 30;
}

String phaseLabel(int week) {
  final w = ((week - 1) % 8) + 1;
  if (w <= 2) return 'تعلّم الأداء: مجموعتان وجهد متوسط';
  if (w <= 4) return 'البناء: 3 مجموعات';
  if (w <= 6) return 'رفع الصعوبة: نسخ أصعب وإيقاع أبطأ';
  if (w == 7) return 'تخفيف الحمل: نصف المجموعات';
  return 'إعادة الاختبار: سجّل أقصى أداء';
}

/// متوسط متحرك لـ 7 أيام (حسب التاريخ لا حسب عدد القراءات).
List<(DateTime, double)> movingAverage7(List<(DateTime, double)> points) {
  final sorted = [...points]..sort((a, b) => a.$1.compareTo(b.$1));
  final out = <(DateTime, double)>[];
  for (final p in sorted) {
    final from = p.$1.subtract(const Duration(days: 6));
    final win = sorted.where((q) => !q.$1.isBefore(from) && !q.$1.isAfter(p.$1)).map((q) => q.$2);
    out.add((p.$1, win.reduce((a, b) => a + b) / win.length));
  }
  return out;
}

class WeekBudget {
  final int budget, consumed, daysLogged, daysLeft;
  const WeekBudget(this.budget, this.consumed, this.daysLogged, this.daysLeft);
  int get remaining => budget - consumed;
  /// المتوسط المسموح لكل يوم متبقٍ (بما فيه اليوم إن لم يُسجّل).
  int? get perRemainingDay => daysLeft > 0 ? (remaining / daysLeft).round() : null;
}

/// ميزانية الأسبوع: logged = خريطة تاريخ → سعرات للأيام المسجلة في هذا الأسبوع.
WeekBudget weekBudget(int weeklyBudget, Map<String, int> logged, DateTime today) {
  final start = weekStartSunday(today);
  var consumed = 0;
  var daysLogged = 0;
  var daysLeft = 0;
  for (var i = 0; i < 7; i++) {
    final d = ymd(start.add(Duration(days: i)));
    final v = logged[d];
    if (v != null) {
      consumed += v;
      daysLogged++;
    } else if (!start.add(Duration(days: i)).isBefore(dateOnly(today))) {
      daysLeft++;
    }
  }
  return WeekBudget(weeklyBudget, consumed, daysLogged, daysLeft);
}

/// عدد الأيام المتتالية تحت الحد الأدنى للسعرات حتى (وقبل) تاريخ معيّن.
int consecutiveLowDays(Map<String, int> kcalByDate, DateTime upTo, int minKcal) {
  var n = 0;
  var d = dateOnly(upTo);
  while (true) {
    final v = kcalByDate[ymd(d)];
    if (v == null || v >= minKcal) break;
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}
