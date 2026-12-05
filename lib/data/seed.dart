// البيانات الأولية من الخطة 1.2 (القسمان 5 و6).
// المعرّفات ثابتة حتى تتطابق على الجوال والكمبيوتر عند المزامنة.
// updated_at = 0 حتى يفوز أي تعديل لاحق منك على هذه القيم.
import 'package:drift/drift.dart';

import '../logic/dates.dart';
import 'db.dart';

class SeedEx {
  final String id, name, equipment, muscle, cues, hint;
  const SeedEx(this.id, this.name, this.equipment, this.muscle, this.cues, this.hint);
}

const seedExercises = <SeedEx>[
  // علوي A
  SeedEx('ex_pushup_handles', 'بوش أب على المقابض', 'push_up_handles', 'صدر',
      'المقبضان بعرض الكتفين والرسغ مستقيم. الجسم خط مستقيم من الرأس للكعب، انزل حتى يقترب صدرك من مستوى المقابض، والكوعان بزاوية 45° تقريبًا. إن صعبت فابدأ على الركبتين.',
      'لقطة جانبية لاستقامة الظهر وعمق النزول، ولقطة علوية لزاوية الكوعين، ومقارنة بين هبوط الحوض والأداء الصحيح.'),
  SeedEx('ex_assisted_pullup', 'سحب بمساعدة القدمين على العقلة', 'pull_up_bar', 'ظهر',
      'كرسي ثابت تحت العقلة والقدمان عليه. اسحب نفسك للأعلى واستعن بقدميك بأقل قدر يكفي، ثم انزل ببطء في 3 ثوانٍ.',
      'لقطة جانبية لوضع الكرسي وكم تدفع القدمان، والصدر يتجه نحو العقلة.'),
  SeedEx('ex_dead_hang', 'التعلّق على العقلة', 'pull_up_bar', 'ظهر وقبضة',
      'امسك العقلة بعرض الكتفين وتعلّق. شد كتفيك قليلًا للأسفل ولا تتركهما ينهاران.',
      'لقطة أمامية للقبضة، ولقطة لوضع الكتف المشدود مقابل المرتخي.'),
  SeedEx('ex_negative_pullup', 'نزول بطيء على العقلة', 'pull_up_bar', 'ظهر',
      'اصعد بالقفز أو على كرسي حتى يصل ذقنك فوق العقلة، ثم انزل ببطء في 4–5 ثوانٍ حتى تمتد ذراعاك.',
      'لقطة جانبية مع عدّاد ثوانٍ، توضح الصعود الآمن والنزول المتحكم.'),
  SeedEx('ex_pike_pushup', 'بايك بوش أب', 'bodyweight', 'أكتاف',
      'ارفع الحوض حتى يصير جسمك مثل حرف V مقلوب، وانزل برأسك نحو الأرض بين يديك ثم ادفع. القدمان قريبتان من اليدين لتسهل الحركة.',
      'لقطة جانبية لشكل V ومسار الرأس.'),
  SeedEx('ex_shoulder_tap', 'بلانك مع لمس الكتف', 'bodyweight', 'جذع',
      'من وضع البوش أب المس كتفك المعاكس بيد واحدة بالتناوب، والحوض ثابت. باعد القدمين لتسهل الحركة.',
      'لقطة أمامية وخلفية تُظهر ثبات الحوض.'),
  // سفلي A
  SeedEx('ex_squat', 'سكوات بوزن الجسم', 'bodyweight', 'أرجل',
      'الذراعان للأمام والقدمان بعرض الكتفين. انزل بالورك للخلف وللأسفل، والركب تتبع أصابع القدم، والكعبان على الأرض.',
      'لقطة جانبية للعمق وزاوية الظهر، ولقطة أمامية للركب دون دخول للداخل.'),
  SeedEx('ex_reverse_lunge', 'لانج خلفي', 'bodyweight', 'أرجل',
      'خطوة للخلف ثم انزل حتى تقترب الركبة الخلفية من الأرض، وادفع بالرجل الأمامية للعودة. استند على الجدار إن احتجت.',
      'لقطة جانبية لطول الخطوة، والركبة الأمامية فوق القدم.'),
  SeedEx('ex_glute_bridge', 'جسر الأرداف', 'bodyweight', 'أرداف',
      'استلقِ والركبتان مثنيتان، وادفع الحوض لأعلى واعصر المؤخرة ثانية في الأعلى.',
      'لقطة جانبية للخط المستقيم من الكتف للركبة.'),
  SeedEx('ex_sl_rdl', 'رومانيان برجل واحدة بوزن الجسم', 'bodyweight', 'خلفية الفخذ',
      'قف على رجل والركبة منثنية قليلًا، ادفع الورك للخلف ومِل للأمام والرجل الأخرى تمتد خلفك، والظهر مستقيم. امسك الجدار بإصبع للتوازن.',
      'لقطة جانبية للظهر المستقيم، ومقارنة بالظهر المقوّس.'),
  SeedEx('ex_plank', 'بلانك', 'bodyweight', 'جذع',
      'على الساعدين، والجسم مستقيم، واشد البطن والمؤخرة.',
      'لقطة جانبية لمستوى الحوض: مرتفع أو منخفض أو صحيح.'),
  SeedEx('ex_dead_bug', 'ديد بق', 'bodyweight', 'جذع',
      'استلقِ والذراعان للأعلى والركبتان 90°، ومد ذراعًا والرجل المعاكسة ببطء، وأسفل الظهر ملتصق بالأرض.',
      'لقطة علوية للأطراف المتعاكسة، ولقطة قريبة لأسفل الظهر.'),
  // علوي B
  SeedEx('ex_incline_pushup', 'بوش أب مائل على المقابض', 'push_up_handles', 'صدر',
      'المقابض أو يداك على حافة سرير أو أريكة ثابتة. كلما انخفض السطح زادت الصعوبة، فاختر ارتفاعًا يسمح بـ 8–12 تكرارًا نظيفًا.',
      'لقطة جانبية بثلاثة ارتفاعات توضح مستويات الصعوبة.'),
  SeedEx('ex_scap_pull', 'سحب الكتف على العقلة', 'pull_up_bar', 'ظهر',
      'تعلّق والذراعان مستقيمتان، وارفع جسمك سنتيمترات قليلة بخفض الكتفين فقط دون ثني الكوعين.',
      'لقطة خلفية تُظهر حركة لوحي الكتف.'),
  SeedEx('ex_assisted_chinup', 'سحب بمساعدة القدمين (قبضة معكوسة)', 'pull_up_bar', 'ظهر وبايسبس',
      'مثل حركة الأحد، لكن الكفان باتجاهك وبعرض الكتفين.',
      'لقطة قريبة لاتجاه القبضة، ثم لقطة الكرسي.'),
  SeedEx('ex_hanging_knee', 'رفع الركب معلّقًا', 'pull_up_bar', 'جذع',
      'تعلّق وارفع ركبتيك نحو صدرك ببطء ودون تأرجح. البديل: رفع الركب استلقاءً.',
      'لقطة جانبية توضح التحكم ومنع التأرجح.'),
  SeedEx('ex_close_pushup', 'بوش أب ضيق على المقابض', 'push_up_handles', 'ترايسبس',
      'قرّب المقابض تحت صدرك، والكوعان ملاصقان للجسم ويتجهان للخلف. ابدأ على الركبتين أو مائلًا إن صعبت.',
      'لقطة علوية لمسافة المقابض، وجانبية للكوعين.'),
  SeedEx('ex_superman', 'سوبرمان', 'bodyweight', 'أسفل الظهر',
      'على بطنك، ارفع ذراعيك وصدرك ورجليك قليلًا، واثبت ثانيتين ثم انزل.',
      'لقطة جانبية للارتفاع البسيط دون ثني الرقبة للخلف.'),
  // سفلي B
  SeedEx('ex_jump_rope', 'فترات حبل القفز', 'jump_rope', 'كارديو',
      'قفزات صغيرة على مقدمة القدم والدوران من الرسغين، على أرض ليّنة وبحذاء مبطّن. إن أتعبت ركبتيك فامشِ سريعًا في المكان.',
      'لقطة جانبية لارتفاع القفزة (2–3 سم)، ولقطة قريبة للرسغين.'),
  SeedEx('ex_tempo_squat', 'سكوات بإيقاع بطيء', 'bodyweight', 'أرجل',
      '3 ثوانٍ نزول، وثانية توقف في الأسفل، ثم صعود عادي.',
      'لقطة جانبية مع عدّاد للإيقاع.'),
  SeedEx('ex_wall_sit', 'جلوس على الجدار', 'bodyweight', 'أرجل',
      'الظهر ملتصق بالجدار، والفخذان قريبان من مستوى الأرض قدر استطاعتك.',
      'لقطة جانبية لزاوية الركبة.'),
  SeedEx('ex_sl_bridge', 'جسر برجل واحدة', 'bodyweight', 'أرداف',
      'مثل جسر الأرداف مع رفع رجل واحدة ممدودة.',
      'لقطة جانبية لثبات الحوض دون ميل.'),
  SeedEx('ex_side_plank', 'بلانك جانبي', 'bodyweight', 'جذع',
      'على الساعد، والجسم خط مستقيم جانبيًا. الأسهل: الركبتان على الأرض.',
      'لقطة أمامية للخط المستقيم من الرأس للقدم.'),
];

/// (معرف الحركة، مجموعات، أدنى تكرار، أعلى تكرار، ثوانٍ، راحة، ملاحظة)
typedef PE = (String, int, int?, int?, int?, int, String);

const seedDays = <(String, int, String, List<PE>)>[
  ('day_upper_a', DateTime.sunday, 'علوي A', [
    ('ex_pushup_handles', 3, 6, 10, null, 75, ''),
    ('ex_assisted_pullup', 3, 5, 8, null, 75, ''),
    ('ex_dead_hang', 3, null, null, 30, 75, '15–30 ث'),
    ('ex_negative_pullup', 3, 3, 4, null, 90, 'نزول 4–5 ث'),
    ('ex_pike_pushup', 3, 6, 10, null, 75, ''),
    ('ex_shoulder_tap', 3, 10, 10, null, 60, 'لكل يد'),
  ]),
  ('day_lower_a', DateTime.monday, 'سفلي A + جذع', [
    ('ex_squat', 3, 12, 15, null, 75, ''),
    ('ex_reverse_lunge', 3, 8, 8, null, 75, 'لكل رجل'),
    ('ex_glute_bridge', 3, 15, 15, null, 60, ''),
    ('ex_sl_rdl', 3, 8, 10, null, 60, 'لكل رجل'),
    ('ex_plank', 3, null, null, 30, 60, '20–30 ث'),
    ('ex_dead_bug', 3, 8, 8, null, 60, 'لكل جهة'),
  ]),
  ('day_upper_b', DateTime.wednesday, 'علوي B', [
    ('ex_incline_pushup', 3, 8, 12, null, 75, ''),
    ('ex_scap_pull', 3, 6, 8, null, 60, ''),
    ('ex_assisted_chinup', 3, 5, 8, null, 75, ''),
    ('ex_hanging_knee', 3, 6, 8, null, 60, ''),
    ('ex_close_pushup', 2, 6, 10, null, 75, ''),
    ('ex_superman', 3, 10, 10, null, 60, ''),
  ]),
  ('day_lower_b', DateTime.thursday, 'سفلي B + حبل', [
    ('ex_jump_rope', 6, null, null, 30, 60, '30 ث قفز + 60 ث راحة'),
    ('ex_tempo_squat', 3, 12, 12, null, 75, 'إيقاع 3-1-1'),
    ('ex_wall_sit', 3, null, null, 40, 60, '20–40 ث'),
    ('ex_sl_bridge', 3, 8, 10, null, 60, 'لكل رجل'),
    ('ex_side_plank', 2, null, null, 25, 60, '15–25 ث لكل جهة'),
  ]),
];

Future<void> seedDatabase(AppDb db) async {
  final today = ymd(DateTime.now());
  await db.batch((b) {
    b.insert(
        db.userProfile,
        UserProfileCompanion.insert(
          id: 'me',
          startDate: today,
          createdAt: const Value(0),
          updatedAt: const Value(0),
        ));
    for (final e in seedExercises) {
      b.insert(
          db.exercises,
          ExercisesCompanion.insert(
            id: e.id,
            name: e.name,
            equipment: e.equipment,
            muscleGroup: e.muscle,
            cues: Value(e.cues),
            videoHint: Value(e.hint),
            createdAt: const Value(0),
            updatedAt: const Value(0),
          ));
    }
    b.insert(
        db.plans,
        PlansCompanion.insert(
          id: 'plan_home_v1',
          name: 'خطة المنزل (8 أسابيع)',
          location: 'home',
          weekStart: today,
          createdAt: const Value(0),
          updatedAt: const Value(0),
        ));
    for (final (dayId, weekday, title, items) in seedDays) {
      b.insert(
          db.planDays,
          PlanDaysCompanion.insert(
            id: dayId,
            planId: 'plan_home_v1',
            weekday: weekday,
            title: title,
            createdAt: const Value(0),
            updatedAt: const Value(0),
          ));
      var i = 0;
      for (final (exId, sets, rMin, rMax, secs, rest, note) in items) {
        b.insert(
            db.planExercises,
            PlanExercisesCompanion.insert(
              id: '${dayId}_$exId',
              planDayId: dayId,
              exerciseId: exId,
              ord: i++,
              sets: sets,
              repsMin: Value(rMin),
              repsMax: Value(rMax),
              seconds: Value(secs),
              restSec: Value(rest),
              note: Value(note),
              createdAt: const Value(0),
              updatedAt: const Value(0),
            ));
      }
    }
  });
}
