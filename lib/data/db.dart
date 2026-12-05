// قاعدة البيانات المحلية (SQLite عبر Drift).
// كل جدول قابل للمزامنة فيه: id, user_id, created_at, updated_at, deleted
// الأوقات محفوظة بالمللي ثانية (int)، والتواريخ نصًا بصيغة YYYY-MM-DD.
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import '../logic/dates.dart';
import 'seed.dart';

part 'db.g.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();
int nowMs() => DateTime.now().millisecondsSinceEpoch;

mixin SyncCols on Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  IntColumn get createdAt => integer().clientDefault(nowMs)();
  IntColumn get updatedAt => integer().clientDefault(nowMs)();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class UserProfile extends Table with SyncCols {
  RealColumn get heightCm => real().withDefault(const Constant(174))();
  RealColumn get startWeightKg => real().withDefault(const Constant(95))();
  IntColumn get birthYear => integer().withDefault(const Constant(1999))();
  TextColumn get sex => text().withDefault(const Constant('male'))();
  RealColumn get activityFactor => real().withDefault(const Constant(1.375))();
  TextColumn get startDate => text()(); // بداية الخطة: YYYY-MM-DD
  IntColumn get goalCalories => integer().withDefault(const Constant(2100))();
  IntColumn get goalProteinG => integer().withDefault(const Constant(150))();
  IntColumn get weeklyBudgetKcal => integer().withDefault(const Constant(14700))();
  IntColumn get minDayKcal => integer().withDefault(const Constant(1600))();
  IntColumn get minDayProteinG => integer().withDefault(const Constant(110))();
}

class Exercises extends Table with SyncCols {
  TextColumn get name => text()();
  TextColumn get equipment => text()(); // push_up_handles | jump_rope | pull_up_bar | bodyweight
  TextColumn get muscleGroup => text()();
  TextColumn get videoHint => text().withDefault(const Constant(''))();
  TextColumn get videoUrl => text().nullable()();
  TextColumn get cues => text().withDefault(const Constant(''))();
  TextColumn get location => text().withDefault(const Constant('home'))();
  // 0.3: شرح مدمج ومرونة
  TextColumn get animKey => text().withDefault(const Constant(''))();
  TextColumn get steps => text().withDefault(const Constant(''))(); // سطر لكل خطوة
  TextColumn get mistakes => text().withDefault(const Constant(''))();
  TextColumn get stress => text().withDefault(const Constant(''))(); // مناطق الضغط: wrist,knee...
  TextColumn get alternatives => text().withDefault(const Constant(''))(); // معرفات البدائل
  BoolColumn get timed => boolean().withDefault(const Constant(false))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
}

/// ألم مؤقت: يستبدل التطبيق الحركات التي تضغط على هذه المنطقة.
class PainFlags extends Table with SyncCols {
  TextColumn get region => text()();
  TextColumn get untilDate => text().nullable()(); // null = حتى تلغيه
  TextColumn get note => text().withDefault(const Constant(''))();
}

class Plans extends Table with SyncCols {
  TextColumn get name => text()();
  TextColumn get location => text()();
  TextColumn get weekStart => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class PlanDays extends Table with SyncCols {
  TextColumn get planId => text()();
  IntColumn get weekday => integer()(); // DateTime.weekday: 1=الاثنين ... 7=الأحد
  TextColumn get title => text()();
}

class PlanExercises extends Table with SyncCols {
  TextColumn get planDayId => text()();
  TextColumn get exerciseId => text()();
  IntColumn get ord => integer()();
  IntColumn get sets => integer()();
  IntColumn get repsMin => integer().nullable()();
  IntColumn get repsMax => integer().nullable()();
  IntColumn get seconds => integer().nullable()();
  IntColumn get restSec => integer().withDefault(const Constant(75))();
  TextColumn get note => text().withDefault(const Constant(''))(); // مثل: لكل رجل
}

class WorkoutSessions extends Table with SyncCols {
  TextColumn get date => text()();
  TextColumn get planDayId => text().nullable()();
  IntColumn get durationMin => integer().nullable()();
  IntColumn get rpe => integer().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class WorkoutLogs extends Table with SyncCols {
  TextColumn get sessionId => text()();
  TextColumn get date => text()();
  TextColumn get exerciseId => text()();
  IntColumn get setNo => integer()();
  IntColumn get reps => integer().nullable()();
  IntColumn get seconds => integer().nullable()();
  RealColumn get weightKg => real().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class DailyNutrition extends Table with SyncCols {
  // id = التاريخ نفسه (YYYY-MM-DD) حتى يكون لكل يوم صف واحد.
  TextColumn get date => text()();
  IntColumn get calories => integer().withDefault(const Constant(0))();
  IntColumn get proteinG => integer().withDefault(const Constant(0))();
  TextColumn get dayType => text().withDefault(const Constant('normal'))(); // normal|big|low
  TextColumn get note => text().withDefault(const Constant(''))();
}

class BodyMeasurements extends Table with SyncCols {
  TextColumn get date => text()();
  RealColumn get weightKg => real()();
  RealColumn get waistCm => real().nullable()();
  TextColumn get photoRef => text().nullable()(); // محلي فقط، لا يُرفع
}

/// إعدادات محلية فقط (لا تُزامن): إعداد Supabase وآخر مزامنة.
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

/// أسماء الجداول القابلة للمزامنة بالترتيب (كما في SQLite و Supabase).
const syncedTables = [
  'user_profile',
  'exercises',
  'plans',
  'plan_days',
  'plan_exercises',
  'workout_sessions',
  'workout_logs',
  'daily_nutrition',
  'body_measurements',
  'pain_flags',
];

@DriftDatabase(tables: [
  UserProfile,
  Exercises,
  Plans,
  PlanDays,
  PlanExercises,
  WorkoutSessions,
  WorkoutLogs,
  DailyNutrition,
  BodyMeasurements,
  PainFlags,
  AppSettings,
])
class AppDb extends _$AppDb {
  AppDb([QueryExecutor? e]) : super(e ?? driftDatabase(name: 'gym_app'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seedDatabase(this);
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(exercises, exercises.animKey);
            await m.addColumn(exercises, exercises.steps);
            await m.addColumn(exercises, exercises.mistakes);
            await m.addColumn(exercises, exercises.stress);
            await m.addColumn(exercises, exercises.alternatives);
            await m.addColumn(exercises, exercises.timed);
            await m.addColumn(exercises, exercises.isCustom);
            await m.createTable(painFlags);
            await seedV2(this);
          }
        },
      );

  // ---------- الإعدادات ----------
  Future<String?> getSetting(String key) async {
    final r = await (select(appSettings)..where((t) => t.key.equals(key))).getSingleOrNull();
    return r?.value;
  }

  Future<void> setSetting(String key, String value) =>
      into(appSettings).insertOnConflictUpdate(AppSetting(key: key, value: value));

  // ---------- الملف الشخصي ----------
  Future<UserProfileData> profile() async =>
      (await (select(userProfile)..where((t) => t.id.equals('me'))).getSingleOrNull()) ??
      (await (select(userProfile)).get()).first;

  Stream<UserProfileData> watchProfile() =>
      (select(userProfile)..where((t) => t.id.equals('me'))).watchSingle();

  Future<void> saveProfile(UserProfileCompanion c) =>
      (update(userProfile)..where((t) => t.id.equals('me')))
          .write(c.copyWith(updatedAt: Value(nowMs())));

  // ---------- الخطة ----------
  Future<List<PlanDay>> activePlanDays() async {
    final plan = await (select(plans)
          ..where((p) => p.isActive.equals(true) & p.deleted.equals(false) & p.location.equals('home')))
        .getSingleOrNull();
    if (plan == null) return [];
    final days = await (select(planDays)..where((d) => d.planId.equals(plan.id) & d.deleted.equals(false))).get();
    // الترتيب يبدأ من الأحد
    return days..sort((a, b) => (a.weekday % 7).compareTo(b.weekday % 7));
  }

  Stream<List<PlanDay>> watchPlanDays() => (select(planDays)
        ..where((d) => d.planId.equals('plan_home_v1') & d.deleted.equals(false)))
      .watch()
      .map((l) => l..sort((a, b) => (a.weekday % 7).compareTo(b.weekday % 7)));

  Stream<List<(PlanExercise, Exercise)>> watchDayExercises(String planDayId) {
    final q = select(planExercises).join([
      innerJoin(exercises, exercises.id.equalsExp(planExercises.exerciseId)),
    ])
      ..where(planExercises.planDayId.equals(planDayId) & planExercises.deleted.equals(false))
      ..orderBy([OrderingTerm(expression: planExercises.ord)]);
    return q.watch().map((rows) => rows.map((r) => (r.readTable(planExercises), r.readTable(exercises))).toList());
  }

  Future<List<(PlanExercise, Exercise)>> dayExercises(String planDayId) async {
    final q = select(planExercises).join([
      innerJoin(exercises, exercises.id.equalsExp(planExercises.exerciseId)),
    ])
      ..where(planExercises.planDayId.equals(planDayId) & planExercises.deleted.equals(false))
      ..orderBy([OrderingTerm(expression: planExercises.ord)]);
    final rows = await q.get();
    return rows.map((r) => (r.readTable(planExercises), r.readTable(exercises))).toList();
  }

  Future<void> updatePlanExercise(String id, PlanExercisesCompanion c) =>
      (update(planExercises)..where((t) => t.id.equals(id)))
          .write(c.copyWith(updatedAt: Value(nowMs())));

  // ---------- جلسات التمرين ----------
  Future<WorkoutSession?> existingSession(String date, String planDayId) => (select(workoutSessions)
        ..where((s) => s.date.equals(date) & s.planDayId.equals(planDayId) & s.deleted.equals(false))
        ..limit(1))
      .getSingleOrNull();

  Future<WorkoutSession> sessionFor(String date, String planDayId) async {
    final existing = await existingSession(date, planDayId);
    if (existing != null) return existing;
    final id = newId();
    await into(workoutSessions)
        .insert(WorkoutSessionsCompanion.insert(id: id, date: date, planDayId: Value(planDayId)));
    return (select(workoutSessions)..where((s) => s.id.equals(id))).getSingle();
  }

  Stream<List<WorkoutLog>> watchSessionLogs(String sessionId) => (select(workoutLogs)
        ..where((l) => l.sessionId.equals(sessionId) & l.deleted.equals(false))
        ..orderBy([(l) => OrderingTerm(expression: l.setNo)]))
      .watch();

  Future<void> addLog({
    required String sessionId,
    required String date,
    required String exerciseId,
    required int setNo,
    int? reps,
    int? seconds,
  }) =>
      into(workoutLogs).insert(WorkoutLogsCompanion.insert(
        id: newId(),
        sessionId: sessionId,
        date: date,
        exerciseId: exerciseId,
        setNo: setNo,
        reps: Value(reps),
        seconds: Value(seconds),
      ));

  Future<void> softDeleteLog(String id) => (update(workoutLogs)..where((t) => t.id.equals(id)))
      .write(WorkoutLogsCompanion(deleted: const Value(true), updatedAt: Value(nowMs())));

  /// آخر أداء لحركة قبل تاريخ معيّن (لعرض "المرة السابقة").
  Future<List<WorkoutLog>> lastPerformance(String exerciseId, String beforeDate) async {
    final last = await (select(workoutLogs)
          ..where((l) =>
              l.exerciseId.equals(exerciseId) & l.deleted.equals(false) & l.date.isSmallerThanValue(beforeDate))
          ..orderBy([(l) => OrderingTerm.desc(l.date)])
          ..limit(1))
        .getSingleOrNull();
    if (last == null) return [];
    return (select(workoutLogs)
          ..where((l) => l.sessionId.equals(last.sessionId) & l.exerciseId.equals(exerciseId) & l.deleted.equals(false))
          ..orderBy([(l) => OrderingTerm(expression: l.setNo)]))
        .get();
  }

  Future<void> finishSession(String id, {int? durationMin, int? rpe, String? notes}) =>
      (update(workoutSessions)..where((t) => t.id.equals(id))).write(WorkoutSessionsCompanion(
        durationMin: Value(durationMin),
        rpe: Value(rpe),
        notes: notes == null ? const Value.absent() : Value(notes),
        updatedAt: Value(nowMs()),
      ));

  // ---------- الأكل ----------
  Future<DailyNutritionData?> nutritionFor(String date) =>
      (select(dailyNutrition)..where((n) => n.id.equals(date) & n.deleted.equals(false))).getSingleOrNull();

  Stream<List<DailyNutritionData>> watchNutritionRange(String from, String to) => (select(dailyNutrition)
        ..where((n) =>
            n.deleted.equals(false) & n.date.isBiggerOrEqualValue(from) & n.date.isSmallerOrEqualValue(to))
        ..orderBy([(n) => OrderingTerm(expression: n.date)]))
      .watch();

  Future<void> saveNutrition(String date, int kcal, int protein, String dayType, String note) =>
      into(dailyNutrition).insertOnConflictUpdate(DailyNutritionCompanion.insert(
        id: date,
        date: date,
        calories: Value(kcal),
        proteinG: Value(protein),
        dayType: Value(dayType),
        note: Value(note),
        deleted: const Value(false),
        updatedAt: Value(nowMs()),
      ));

  // ---------- الوزن ----------
  Stream<List<BodyMeasurement>> watchMeasurements() => (select(bodyMeasurements)
        ..where((m) => m.deleted.equals(false))
        ..orderBy([(m) => OrderingTerm(expression: m.date)]))
      .watch();

  Future<void> addMeasurement(String date, double weight, double? waist) =>
      into(bodyMeasurements).insert(BodyMeasurementsCompanion.insert(
          id: newId(), date: date, weightKg: weight, waistCm: Value(waist)));

  Future<void> softDeleteMeasurement(String id) =>
      (update(bodyMeasurements)..where((t) => t.id.equals(id)))
          .write(BodyMeasurementsCompanion(deleted: const Value(true), updatedAt: Value(nowMs())));

  // ---------- الحركات ----------
  Stream<List<Exercise>> watchExercises() => (select(exercises)
        ..where((e) => e.deleted.equals(false))
        ..orderBy([(e) => OrderingTerm(expression: e.muscleGroup), (e) => OrderingTerm(expression: e.name)]))
      .watch();

  Future<void> setVideoUrl(String id, String? url) => (update(exercises)..where((t) => t.id.equals(id)))
      .write(ExercisesCompanion(videoUrl: Value(url), updatedAt: Value(nowMs())));

  // ---------- تعديل الخطة ----------
  Future<Exercise?> exerciseById(String id) =>
      (select(exercises)..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<List<Exercise>> allExercises() =>
      (select(exercises)..where((e) => e.deleted.equals(false))..orderBy([(e) => OrderingTerm(expression: e.name)])).get();

  Future<void> addPlanExercise(String dayId, String exerciseId, {bool timed = false}) async {
    final existing = await (select(planExercises)
          ..where((p) => p.planDayId.equals(dayId) & p.deleted.equals(false)))
        .get();
    final ord = existing.isEmpty ? 0 : existing.map((e) => e.ord).reduce((a, b) => a > b ? a : b) + 1;
    await into(planExercises).insert(PlanExercisesCompanion.insert(
      id: newId(),
      planDayId: dayId,
      exerciseId: exerciseId,
      ord: ord,
      sets: 3,
      repsMin: Value(timed ? null : 8),
      repsMax: Value(timed ? null : 12),
      seconds: Value(timed ? 30 : null),
      restSec: const Value(60),
    ));
  }

  Future<void> removePlanExercise(String id) => updatePlanExercise(id, const PlanExercisesCompanion(deleted: Value(true)));

  Future<void> reorderPlanExercises(List<String> idsInOrder) async {
    await transaction(() async {
      for (var i = 0; i < idsInOrder.length; i++) {
        await updatePlanExercise(idsInOrder[i], PlanExercisesCompanion(ord: Value(i)));
      }
    });
  }

  Future<void> updatePlanDay(String id, PlanDaysCompanion c) =>
      (update(planDays)..where((t) => t.id.equals(id))).write(c.copyWith(updatedAt: Value(nowMs())));

  Future<String> addPlanDay(int weekday, String title) async {
    final id = newId();
    await into(planDays).insert(
        PlanDaysCompanion.insert(id: id, planId: 'plan_home_v1', weekday: weekday, title: title));
    return id;
  }

  Future<void> deletePlanDay(String id) => updatePlanDay(id, const PlanDaysCompanion(deleted: Value(true)));

  /// يرجع الخطة كما كانت في البداية، ويخفي أي يوم أو حركة أضفتها.
  Future<void> resetPlan() async {
    final now = nowMs();
    await transaction(() async {
      await (update(planDays)..where((d) => d.planId.equals('plan_home_v1')))
          .write(PlanDaysCompanion(deleted: const Value(true), updatedAt: Value(now)));
      await (update(planExercises)).write(PlanExercisesCompanion(deleted: const Value(true), updatedAt: Value(now)));
      await seedPlanRows(this, updatedAt: now + 1);
    });
  }

  Future<String> addCustomExercise({
    required String name,
    required String equipment,
    required String muscle,
    required String cues,
    required String animKey,
    required bool timed,
    required List<String> stress,
  }) async {
    final id = 'custom_${newId()}';
    await into(exercises).insert(ExercisesCompanion.insert(
      id: id,
      name: name,
      equipment: equipment,
      muscleGroup: muscle,
      cues: Value(cues),
      animKey: Value(animKey),
      timed: Value(timed),
      stress: Value(stress.join(',')),
      isCustom: const Value(true),
    ));
    return id;
  }

  Future<void> updateExercise(String id, ExercisesCompanion c) =>
      (update(exercises)..where((t) => t.id.equals(id))).write(c.copyWith(updatedAt: Value(nowMs())));

  // ---------- الألم ----------
  Stream<List<PainFlag>> watchActivePain() {
    final today = ymd(DateTime.now());
    return (select(painFlags)
          ..where((p) => p.deleted.equals(false) & (p.untilDate.isNull() | p.untilDate.isBiggerOrEqualValue(today))))
        .watch();
  }

  Future<void> setPain(String region, String? untilDate) async {
    final existing = await (select(painFlags)..where((p) => p.region.equals(region) & p.deleted.equals(false))).get();
    for (final e in existing) {
      await (update(painFlags)..where((t) => t.id.equals(e.id)))
          .write(PainFlagsCompanion(deleted: const Value(true), updatedAt: Value(nowMs())));
    }
    await into(painFlags).insert(PainFlagsCompanion.insert(id: newId(), region: region, untilDate: Value(untilDate)));
  }

  Future<void> clearPain(String region) async {
    await (update(painFlags)..where((p) => p.region.equals(region) & p.deleted.equals(false)))
        .write(PainFlagsCompanion(deleted: const Value(true), updatedAt: Value(nowMs())));
  }

  // ---------- تصدير/استيراد عام (للنسخ الاحتياطي والمزامنة) ----------
  Future<List<Map<String, Object?>>> rawRows(String table, {int? updatedAfter}) async {
    _checkTable(table);
    final rows = updatedAfter == null
        ? await customSelect('SELECT * FROM $table').get()
        : await customSelect('SELECT * FROM $table WHERE updated_at > ?',
            variables: [Variable.withInt(updatedAfter)]).get();
    return rows.map((r) => Map<String, Object?>.from(r.data)).toList();
  }

  /// يدمج صفًا: يُعتمد الأحدث حسب updated_at (آخر تعديل يفوز).
  /// يرجع true إن كُتب الصف.
  Future<bool> mergeRawRow(String table, Map<String, Object?> row) async {
    _checkTable(table);
    final id = row['id'];
    final local = await customSelect('SELECT updated_at FROM $table WHERE id = ?',
        variables: [Variable(id)]).getSingleOrNull();
    final remoteUpdated = (row['updated_at'] as num?)?.toInt() ?? 0;
    if (local != null && (local.data['updated_at'] as int) >= remoteUpdated) return false;
    final cols = await _columns(table);
    final keys = row.keys.where(cols.contains).toList();
    final values = keys.map((k) {
      final v = row[k];
      if (v is bool) return v ? 1 : 0;
      return v;
    }).toList();
    await customStatement(
      'INSERT OR REPLACE INTO $table (${keys.join(',')}) VALUES (${List.filled(keys.length, '?').join(',')})',
      values,
    );
    return true;
  }

  final Map<String, Set<String>> _colCache = {};
  Future<Set<String>> _columns(String table) async {
    if (_colCache[table] != null) return _colCache[table]!;
    final info = await customSelect('PRAGMA table_info($table)').get();
    return _colCache[table] = info.map((r) => r.data['name'] as String).toSet();
  }

  void _checkTable(String t) {
    if (!syncedTables.contains(t)) throw ArgumentError('جدول غير معروف: $t');
  }
}
