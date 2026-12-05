// استبدال الحركات مؤقتًا عند الألم. دالة صافية قابلة للاختبار.
import '../data/db.dart';
import '../data/seed.dart' show painRegionsAr;

Set<String> splitCsv(String s) => s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();

class Resolved {
  final PlanExercise pe;
  final Exercise original;
  final Exercise? shown; // null = تُخطّى اليوم
  final String? reason;
  const Resolved(this.pe, this.original, this.shown, this.reason);
  bool get replaced => shown != null && shown!.id != original.id;
  bool get skipped => shown == null;

  /// هل المجموعة بالثواني؟ (حسب الحركة المعروضة فعلًا)
  bool get timed => replaced ? shown!.timed : pe.seconds != null;
  int get seconds => pe.seconds ?? 30;
  int get repsMin => pe.repsMin ?? 8;
  int get repsMax => pe.repsMax ?? 12;
}

Resolved resolveExercise(PlanExercise pe, Exercise ex, Set<String> regions, Map<String, Exercise> all) {
  final hits = splitCsv(ex.stress).intersection(regions);
  if (hits.isEmpty) return Resolved(pe, ex, ex, null);
  final why = 'بدّلناها مؤقتًا بسبب ألم ${hits.map((h) => painRegionsAr[h] ?? h).join(' و')}';
  bool safe(Exercise e) => !e.deleted && splitCsv(e.stress).intersection(regions).isEmpty;
  for (final id in splitCsv(ex.alternatives)) {
    final alt = all[id];
    if (alt != null && safe(alt)) return Resolved(pe, ex, alt, why);
  }
  final sameGroup = all.values.where((e) => e.id != ex.id && e.muscleGroup == ex.muscleGroup && safe(e));
  if (sameGroup.isNotEmpty) return Resolved(pe, ex, sameGroup.first, why);
  return Resolved(pe, ex, null, 'تُخطّى اليوم بسبب ألم ${hits.map((h) => painRegionsAr[h] ?? h).join(' و')}');
}

List<Resolved> resolveDay(List<(PlanExercise, Exercise)> items, Set<String> regions, Map<String, Exercise> all) =>
    [for (final (pe, ex) in items) resolveExercise(pe, ex, regions, all)];
