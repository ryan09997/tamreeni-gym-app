import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/logic/calc.dart';
import 'package:gym_app/logic/dates.dart';

void main() {
  test('أرقام الخطة 1.2: BMR و TDEE و BMI', () {
    final b = bmr(weightKg: 95, heightCm: 174, age: 27, male: true);
    expect(b.round(), 1908);
    expect(tdee(b, 1.375).round(), closeTo(2620, 5));
    expect(bmi(95, 174), closeTo(31.4, 0.05));
  });

  test('رقم الأسبوع والتدرج', () {
    final start = DateTime(2026, 12, 6);
    expect(planWeek(start, DateTime(2026, 12, 6)), 1);
    expect(planWeek(start, DateTime(2026, 12, 13)), 2);
    expect(planWeek(start, DateTime(2027, 1, 3)), 5);
    expect(planWeek(start, DateTime(2026, 12, 1)), 1);
    expect(setsForWeek(3, 1), 2);
    expect(setsForWeek(3, 3), 3);
    expect(setsForWeek(3, 7), 2);
    expect(setsForWeek(2, 7), 1);
    expect(setsForWeek(3, 9), 2, reason: 'الدورة تتكرر بعد 8 أسابيع');
    expect(setsForWeek(6, 1, isRope: true), 6);
    expect(setsForWeek(6, 3, isRope: true), 8);
    expect(ropeSecondsForWeek(5), 40);
  });

  test('البروتين والخطوات تدريجيًا', () {
    expect(proteinTargetForWeek(1, 150), 100);
    expect(proteinTargetForWeek(4, 150), 125);
    expect(proteinTargetForWeek(5, 150), 150);
    expect(minProteinForWeek(2, 110), 90);
    expect(minProteinForWeek(3, 110), 110);
    expect(stepsTargetForWeek(1), 6000);
    expect(stepsTargetForWeek(4), 7000);
    expect(stepsTargetForWeek(6), 8000);
  });

  test('الأسبوع يبدأ الأحد', () {
    expect(ymd(weekStartSunday(DateTime(2026, 12, 5))), '2026-11-29'); // السبت
    expect(ymd(weekStartSunday(DateTime(2026, 12, 6))), '2026-12-06'); // الأحد
  });

  test('ميزانية الأسبوع', () {
    final today = DateTime(2026, 12, 8); // الثلاثاء
    final b = weekBudget(14700, {'2026-12-06': 2000, '2026-12-07': 2800}, today);
    expect(b.consumed, 4800);
    expect(b.remaining, 9900);
    expect(b.daysLogged, 2);
    expect(b.daysLeft, 5); // الثلاثاء حتى السبت
    expect(b.perRemainingDay, 1980);
  });

  test('متوسط 7 أيام', () {
    final pts = [
      (DateTime(2026, 1, 1), 95.0),
      (DateTime(2026, 1, 2), 94.0),
      (DateTime(2026, 1, 10), 93.0),
    ];
    final a = movingAverage7(pts);
    expect(a[0].$2, 95.0);
    expect(a[1].$2, 94.5);
    expect(a[2].$2, 93.0, reason: 'القراءات الأقدم من 7 أيام لا تدخل');
  });

  test('أيام متتالية تحت الحد الأدنى', () {
    final m = {'2026-12-01': 1200, '2026-12-02': 1400, '2026-12-03': 1500, '2026-11-30': 2000};
    expect(consecutiveLowDays(m, DateTime(2026, 12, 3), 1600), 3);
    expect(consecutiveLowDays(m, DateTime(2026, 12, 4), 1600), 0);
  });
}
