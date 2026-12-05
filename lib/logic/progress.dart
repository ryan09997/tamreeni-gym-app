// السلسلة والإنجازات والزيادة التلقائية: دوال صافية قابلة للاختبار.
import '../data/db.dart';
import 'dates.dart';

/// أيام الحركة: يوم فيه جلسة تمرين أو خطوات ≥ الهدف.
Set<String> activeDays(List<WorkoutSession> sessions, List<DailyStep> steps, int stepsTarget) => {
      for (final s in sessions) s.date,
      for (final d in steps)
        if (d.steps >= stepsTarget) d.date,
    };

/// عدد الأيام المتتالية حتى اليوم (أو أمس إن لم يكتمل اليوم بعد).
int dayStreak(Set<String> days, DateTime today) {
  var d = DateTime(today.year, today.month, today.day);
  if (!days.contains(ymd(d))) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (days.contains(ymd(d))) {
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}

/// أسابيع متتالية فيها [perWeek] جلسات أو أكثر (الأسبوع الحالي يُحسب إن اكتمل).
int weekStreak(List<WorkoutSession> sessions, DateTime today, {int perWeek = 3}) {
  final counts = <String, int>{};
  for (final s in sessions) {
    final w = ymd(weekStartSunday(parseYmd(s.date)));
    counts[w] = (counts[w] ?? 0) + 1;
  }
  var w = weekStartSunday(today);
  if ((counts[ymd(w)] ?? 0) < perWeek) w = w.subtract(const Duration(days: 7));
  var n = 0;
  while ((counts[ymd(w)] ?? 0) >= perWeek) {
    n++;
    w = w.subtract(const Duration(days: 7));
  }
  return n;
}

class Achievement {
  final String id, title, desc, emoji;
  final bool done;
  final double progress; // 0..1
  const Achievement(this.id, this.title, this.desc, this.emoji, this.done, this.progress);
}

List<Achievement> achievements({
  required int sessions,
  required int sets,
  required int bestSteps,
  required int dayStreakNow,
  required int bestWeekSessions,
  required double lostKg,
}) {
  Achievement a(String id, String t, String d, String e, num v, num goal) =>
      Achievement(id, t, d, e, v >= goal, (v / goal).clamp(0, 1).toDouble());
  return [
    a('first', 'البداية', 'أول جلسة تمرين', '🌱', sessions, 1),
    a('s10', 'منتظم', '10 جلسات', '🔥', sessions, 10),
    a('s30', 'ما يوقف', '30 جلسة', '🏅', sessions, 30),
    a('sets500', 'خمسمية', '500 مجموعة', '💪', sets, 500),
    a('week4', 'أسبوع كامل', '4 جلسات في أسبوع واحد', '📅', bestWeekSessions, 4),
    a('steps10k', 'عشرة آلاف', '10,000 خطوة في يوم', '🚶', bestSteps, 10000),
    a('streak7', 'سبعة على سبعة', 'سلسلة 7 أيام حركة', '⚡', dayStreakNow, 7),
    a('kg2', 'أول 2 كيلو', 'نزول 2 كغ من البداية', '📉', lostKg, 2),
    a('kg5', 'خمسة كيلو', 'نزول 5 كغ', '🎯', lostKg, 5),
    a('kg10', 'عشرة كيلو', 'نزول 10 كغ', '🏆', lostKg, 10),
  ];
}

/// اقتراح زيادة: إذا وصلت لأعلى التكرار (أو الوقت) في كل المجموعات بآخر جلستين.
/// يرجع نص الاقتراح أو null.
String? progressionHint(PlanExercise pe, Exercise ex, List<List<WorkoutLog>> lastSessions) {
  if (lastSessions.length < 2) return null;
  bool hit(List<WorkoutLog> logs) {
    if (logs.length < pe.sets) return false;
    if (pe.seconds != null) return logs.every((l) => (l.seconds ?? 0) >= pe.seconds!);
    return logs.every((l) => (l.reps ?? 0) >= (pe.repsMax ?? 12));
  }

  if (!lastSessions.take(2).every(hit)) return null;
  if (pe.seconds != null) return 'زِد 5–10 ثوانٍ';
  if ((pe.repsMax ?? 12) >= 15 && ex.harder.isNotEmpty) return 'جرّب النسخة الأصعب';
  return 'زِد تكرارين للهدف';
}
