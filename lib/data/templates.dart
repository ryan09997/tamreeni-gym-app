// قوالب جداول جاهزة (النسخة 0.4). كل قالب يُنسخ إلى خطة جديدة تعدّلها كما تحب.
// (معرف الحركة، المجموعات، أقل تكرار، أعلى تكرار، ثوانٍ، راحة)
typedef TItem = (String ex, int sets, int? rMin, int? rMax, int? secs, int rest);

class PlanTemplate {
  final String id, name, desc;
  final List<(int weekday, String title, List<TItem> items)> days;
  const PlanTemplate(this.id, this.name, this.desc, this.days);
}

const planTemplates = <PlanTemplate>[
  PlanTemplate('fat_hiit', 'حرق دهون: HIIT + قوة', '4 أيام. دائرتان HIIT سريعتان ويومان قوة، مع راحة قصيرة لرفع الحرق.', [
    (7, 'دائرة HIIT A', [
      ('ex_high_skip', 3, null, null, 30, 30),
      ('ex_squat', 3, 12, 15, null, 30),
      ('ex_mountain_climber', 3, null, null, 30, 30),
      ('ex_incline_pushup', 3, 8, 12, null, 30),
      ('ex_star_jump', 3, null, null, 30, 30),
      ('ex_reverse_crunch', 3, 10, 12, null, 45),
    ]),
    (1, 'قوة علوي + بطن', [
      ('ex_pushup_handles', 3, 6, 12, null, 75),
      ('ex_assisted_pullup', 3, 5, 8, null, 75),
      ('ex_bench_dips', 3, 8, 12, null, 60),
      ('ex_bicycle', 3, 12, 16, null, 45),
      ('ex_plank', 3, null, null, 30, 45),
    ]),
    (3, 'دائرة HIIT B', [
      ('ex_butt_kick', 3, null, null, 30, 30),
      ('ex_split_squat', 3, 8, 10, null, 30),
      ('ex_skater', 3, null, null, 30, 30),
      ('ex_glute_bridge', 3, 12, 15, null, 30),
      ('ex_shoulder_tap', 3, 10, 16, null, 30),
      ('ex_heel_touch', 3, 16, 20, null, 45),
    ]),
    (4, 'أرجل + حبل', [
      ('ex_squat', 3, 12, 15, null, 60),
      ('ex_reverse_lunge', 3, 8, 10, null, 60),
      ('ex_sl_bridge', 3, 10, 12, null, 45),
      ('ex_calf_raise', 3, 15, 20, null, 45),
      ('ex_jump_rope', 6, null, null, 30, 45),
    ]),
  ]),
  PlanTemplate('abs_core', 'بطن وجذع مركّز', '4 أيام. جسم كامل مع تركيز يومي على البطن والخواصر وأسفل الظهر.', [
    (7, 'علوي + بطن', [
      ('ex_pushup_handles', 3, 6, 12, null, 75),
      ('ex_assisted_pullup', 3, 5, 8, null, 75),
      ('ex_crunch', 3, 12, 15, null, 45),
      ('ex_side_plank', 2, null, null, 25, 45),
      ('ex_dead_bug', 3, 8, 10, null, 45),
    ]),
    (1, 'أرجل + خواصر', [
      ('ex_squat', 3, 12, 15, null, 60),
      ('ex_glute_bridge', 3, 12, 15, null, 45),
      ('ex_russian_twist', 3, 12, 16, null, 45),
      ('ex_oblique_crunch', 3, 10, 12, null, 45),
      ('ex_bird_dog', 3, 8, 10, null, 45),
    ]),
    (3, 'دائرة بطن + حرق', [
      ('ex_mountain_climber', 3, null, null, 30, 30),
      ('ex_bicycle', 3, 12, 16, null, 30),
      ('ex_reverse_crunch', 3, 10, 12, null, 30),
      ('ex_plank', 3, null, null, 30, 30),
      ('ex_high_skip', 3, null, null, 30, 45),
    ]),
    (4, 'عقلة + جذع', [
      ('ex_scap_pull', 3, 6, 10, null, 60),
      ('ex_hanging_knee', 3, 6, 10, null, 60),
      ('ex_superman', 3, 10, 12, null, 45),
      ('ex_tuck_crunch', 3, 10, 12, null, 45),
      ('ex_vacuum', 3, null, null, 20, 30),
    ]),
  ]),
  PlanTemplate('beginner_full', 'مبتدئ جسم كامل', '3 أيام سهلة (أحد، ثلاثاء، خميس) لمن يرجع للتمرين بعد انقطاع.', [
    (7, 'جسم كامل A', [
      ('ex_box_squat', 2, 10, 12, null, 60),
      ('ex_wall_pushup', 2, 10, 12, null, 60),
      ('ex_glute_bridge', 2, 12, 15, null, 45),
      ('ex_dead_hang', 2, null, null, 15, 60),
      ('ex_dead_bug', 2, 6, 8, null, 45),
    ]),
    (2, 'جسم كامل B', [
      ('ex_squat', 2, 8, 12, null, 60),
      ('ex_incline_pushup', 2, 8, 10, null, 60),
      ('ex_bird_dog', 2, 8, 10, null, 45),
      ('ex_march', 3, null, null, 60, 30),
      ('ex_plank', 2, null, null, 20, 45),
    ]),
    (4, 'جسم كامل C', [
      ('ex_split_squat', 2, 6, 8, null, 60),
      ('ex_knee_pushup', 2, 8, 10, null, 60),
      ('ex_superman', 2, 8, 10, null, 45),
      ('ex_side_leg_raise', 2, 10, 12, null, 45),
      ('ex_crunch', 2, 10, 12, null, 45),
    ]),
  ]),
  PlanTemplate('blank', 'جدول فارغ', 'ابنِ جدولك من الصفر: أضف الأيام والحركات اللي تبيها.', []),
];
