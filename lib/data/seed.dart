// البيانات الأولية من الخطة 1.2 (القسمان 5 و6) + شرح مدمج لكل حركة (النسخة 0.3).
// المعرّفات ثابتة حتى تتطابق على الجوال والكمبيوتر عند المزامنة.
// updated_at = 0 حتى يفوز أي تعديل لاحق منك على هذه القيم.
import 'package:drift/drift.dart';

import '../logic/dates.dart';
import 'db.dart';
import 'library.dart';

/// مناطق الألم التي يفهمها التطبيق.
const painRegionsAr = {
  'wrist': 'الرسغ',
  'elbow': 'الكوع',
  'shoulder': 'الكتف',
  'lower_back': 'أسفل الظهر',
  'knee': 'الركبة',
  'ankle': 'الكاحل',
};

class SeedEx {
  final String id, name, equipment, muscle, cues, hint, anim;
  final List<String> steps, mistakes, stress, alternatives;
  final bool timed;
  const SeedEx(
    this.id,
    this.name,
    this.equipment,
    this.muscle,
    this.cues,
    this.hint, {
    required this.anim,
    required this.steps,
    required this.mistakes,
    this.stress = const [],
    this.alternatives = const [],
    this.timed = false,
  });
}

const seedExercises = <SeedEx>[
  // ---------------- علوي A ----------------
  SeedEx('ex_pushup_handles', 'بوش أب على المقابض', 'push_up_handles', 'صدر',
      'المقبضان بعرض الكتفين والرسغ مستقيم. الجسم خط مستقيم من الرأس للكعب، انزل حتى يقترب صدرك من مستوى المقابض، والكوعان بزاوية 45° تقريبًا. إن صعبت فابدأ على الركبتين.',
      'لقطة جانبية لاستقامة الظهر وعمق النزول، ولقطة علوية لزاوية الكوعين.',
      anim: 'pushup',
      steps: ['ضع المقبضين تحت كتفيك وامسكهما', 'شد البطن والمؤخرة حتى يصير جسمك خطًا واحدًا', 'انزل ببطء والكوعان للخلف بزاوية مائلة', 'ادفع للأعلى وازفر'],
      mistakes: ['هبوط الحوض أو ارتفاعه', 'فتح الكوعين للجانب بزاوية 90°'],
      stress: ['shoulder', 'elbow'],
      alternatives: ['ex_knee_pushup', 'ex_incline_pushup', 'ex_wall_pushup']),
  SeedEx('ex_assisted_pullup', 'سحب بمساعدة القدمين على العقلة', 'pull_up_bar', 'ظهر',
      'كرسي ثابت تحت العقلة والقدمان عليه. اسحب نفسك للأعلى واستعن بقدميك بأقل قدر يكفي، ثم انزل ببطء في 3 ثوانٍ.',
      'لقطة جانبية لوضع الكرسي وكم تدفع القدمان.',
      anim: 'assisted_pullup',
      steps: ['ضع كرسيًا ثابتًا تحت العقلة', 'امسك العقلة وقدماك على الكرسي', 'اسحب صدرك نحو العقلة بأقل دفع من القدمين', 'انزل ببطء في 3 ثوانٍ'],
      mistakes: ['الدفع بالقدمين أكثر من اللازم', 'النزول بسرعة'],
      stress: ['shoulder', 'elbow', 'wrist'],
      alternatives: ['ex_superman', 'ex_bird_dog']),
  SeedEx('ex_dead_hang', 'التعلّق على العقلة', 'pull_up_bar', 'ظهر وقبضة',
      'امسك العقلة بعرض الكتفين وتعلّق. شد كتفيك قليلًا للأسفل ولا تتركهما ينهاران.',
      'لقطة أمامية للقبضة، ولقطة لوضع الكتف المشدود مقابل المرتخي.',
      anim: 'dead_hang',
      steps: ['امسك العقلة بعرض الكتفين', 'ارفع قدميك وتعلّق', 'أبعد كتفيك عن أذنيك قليلًا', 'تنفس بهدوء حتى ينتهي الوقت'],
      mistakes: ['ارتخاء الكتفين حتى الأذنين', 'النزول بقفزة'],
      stress: ['shoulder', 'wrist'],
      alternatives: ['ex_superman', 'ex_bird_dog'],
      timed: true),
  SeedEx('ex_negative_pullup', 'نزول بطيء على العقلة', 'pull_up_bar', 'ظهر',
      'اصعد بالقفز أو على كرسي حتى يصل ذقنك فوق العقلة، ثم انزل ببطء في 4–5 ثوانٍ حتى تمتد ذراعاك.',
      'لقطة جانبية مع عدّاد ثوانٍ، توضح الصعود الآمن والنزول المتحكم.',
      anim: 'negative_pullup',
      steps: ['اصعد على الكرسي حتى يصير ذقنك فوق العقلة', 'ارفع قدميك', 'انزل ببطء شديد في 4–5 ثوانٍ', 'ضع قدميك على الكرسي وكرر'],
      mistakes: ['السقوط السريع في آخر النزول', 'القفز من الأعلى'],
      stress: ['shoulder', 'elbow', 'wrist'],
      alternatives: ['ex_assisted_pullup', 'ex_superman']),
  SeedEx('ex_pike_pushup', 'بايك بوش أب', 'bodyweight', 'أكتاف',
      'ارفع الحوض حتى يصير جسمك مثل حرف V مقلوب، وانزل برأسك نحو الأرض بين يديك ثم ادفع. القدمان قريبتان من اليدين لتسهل الحركة.',
      'لقطة جانبية لشكل V ومسار الرأس.',
      anim: 'pike_pushup',
      steps: ['ابدأ من وضع البوش أب', 'ارفع الحوض حتى يصير جسمك مثل V مقلوب', 'انزل برأسك بين يديك', 'ادفع الأرض للعودة'],
      mistakes: ['نزول الحوض أثناء الحركة', 'الضغط على الرقبة'],
      stress: ['shoulder', 'wrist'],
      alternatives: ['ex_wall_pushup', 'ex_dead_bug']),
  SeedEx('ex_shoulder_tap', 'بلانك مع لمس الكتف', 'bodyweight', 'جذع',
      'من وضع البوش أب المس كتفك المعاكس بيد واحدة بالتناوب، والحوض ثابت. باعد القدمين لتسهل الحركة.',
      'لقطة أمامية وخلفية تُظهر ثبات الحوض.',
      anim: 'shoulder_tap',
      steps: ['ابدأ من أعلى وضع البوش أب', 'باعد قدميك قليلًا', 'المس كتفك المعاكس بيد واحدة', 'بدّل اليد والحوض ثابت'],
      mistakes: ['تأرجح الحوض يمينًا ويسارًا', 'الإسراع'],
      stress: ['wrist', 'shoulder'],
      alternatives: ['ex_plank', 'ex_dead_bug']),
  // ---------------- سفلي A ----------------
  SeedEx('ex_squat', 'سكوات بوزن الجسم', 'bodyweight', 'أرجل',
      'الذراعان للأمام والقدمان بعرض الكتفين. انزل بالورك للخلف وللأسفل، والركب تتبع أصابع القدم، والكعبان على الأرض.',
      'لقطة جانبية للعمق وزاوية الظهر، ولقطة أمامية للركب.',
      anim: 'squat',
      steps: ['القدمان بعرض الكتفين والذراعان للأمام', 'ادفع الورك للخلف وانزل', 'الركب باتجاه أصابع القدم', 'اصعد بدفع الأرض بكامل القدم'],
      mistakes: ['دخول الركب للداخل', 'رفع الكعبين'],
      stress: ['knee'],
      alternatives: ['ex_box_squat', 'ex_glute_bridge']),
  SeedEx('ex_reverse_lunge', 'لانج خلفي', 'bodyweight', 'أرجل',
      'خطوة للخلف ثم انزل حتى تقترب الركبة الخلفية من الأرض، وادفع بالرجل الأمامية للعودة. استند على الجدار إن احتجت.',
      'لقطة جانبية لطول الخطوة، والركبة الأمامية فوق القدم.',
      anim: 'reverse_lunge',
      steps: ['قف مستقيمًا', 'ارجع خطوة واسعة للخلف', 'انزل حتى تقترب الركبة الخلفية من الأرض', 'ادفع بالرجل الأمامية وارجع'],
      mistakes: ['خطوة قصيرة تضغط الركبة الأمامية', 'ميل الجذع للأمام كثيرًا'],
      stress: ['knee'],
      alternatives: ['ex_box_squat', 'ex_glute_bridge']),
  SeedEx('ex_glute_bridge', 'جسر الأرداف', 'bodyweight', 'أرداف',
      'استلقِ والركبتان مثنيتان، وادفع الحوض لأعلى واعصر المؤخرة ثانية في الأعلى.',
      'لقطة جانبية للخط المستقيم من الكتف للركبة.',
      anim: 'glute_bridge',
      steps: ['استلقِ على ظهرك والركبتان مثنيتان', 'القدمان على الأرض قريبتان من المؤخرة', 'ادفع الحوض للأعلى واعصر ثانية', 'انزل ببطء'],
      mistakes: ['تقويس أسفل الظهر بدل رفع الحوض', 'الدفع بأصابع القدم'],
      alternatives: ['ex_sl_bridge']),
  SeedEx('ex_sl_rdl', 'رومانيان برجل واحدة بوزن الجسم', 'bodyweight', 'خلفية الفخذ',
      'قف على رجل والركبة منثنية قليلًا، ادفع الورك للخلف ومِل للأمام والرجل الأخرى تمتد خلفك، والظهر مستقيم. امسك الجدار بإصبع للتوازن.',
      'لقطة جانبية للظهر المستقيم، ومقارنة بالظهر المقوّس.',
      anim: 'sl_rdl',
      steps: ['قف على رجل والركبة منثنية قليلًا', 'مِل بجذعك للأمام والرجل الأخرى للخلف', 'الظهر مستقيم كاللوح', 'ارجع بعصر المؤخرة'],
      mistakes: ['تقويس الظهر', 'دوران الحوض للجانب'],
      stress: ['lower_back', 'ankle'],
      alternatives: ['ex_glute_bridge', 'ex_sl_bridge']),
  SeedEx('ex_plank', 'بلانك', 'bodyweight', 'جذع',
      'على الساعدين، والجسم مستقيم، واشد البطن والمؤخرة.',
      'لقطة جانبية لمستوى الحوض: مرتفع أو منخفض أو صحيح.',
      anim: 'plank',
      steps: ['الساعدان على الأرض والكوعان تحت الكتفين', 'مد رجليك خلفك', 'شد البطن والمؤخرة', 'تنفس بهدوء حتى ينتهي الوقت'],
      mistakes: ['هبوط الحوض', 'حبس النفس'],
      stress: ['shoulder', 'elbow'],
      alternatives: ['ex_dead_bug'],
      timed: true),
  SeedEx('ex_dead_bug', 'ديد بق', 'bodyweight', 'جذع',
      'استلقِ والذراعان للأعلى والركبتان 90°، ومد ذراعًا والرجل المعاكسة ببطء، وأسفل الظهر ملتصق بالأرض.',
      'لقطة علوية للأطراف المتعاكسة، ولقطة قريبة لأسفل الظهر.',
      anim: 'dead_bug',
      steps: ['استلقِ والذراعان للسقف والركبتان بزاوية 90°', 'الصق أسفل ظهرك بالأرض', 'مد ذراعًا والرجل المعاكسة ببطء', 'ارجع وبدّل الجهة'],
      mistakes: ['ارتفاع أسفل الظهر عن الأرض', 'الإسراع'],
      alternatives: ['ex_lying_knee']),
  // ---------------- علوي B ----------------
  SeedEx('ex_incline_pushup', 'بوش أب مائل على المقابض', 'push_up_handles', 'صدر',
      'المقابض أو يداك على حافة سرير أو أريكة ثابتة. كلما انخفض السطح زادت الصعوبة، فاختر ارتفاعًا يسمح بـ 8–12 تكرارًا نظيفًا.',
      'لقطة جانبية بثلاثة ارتفاعات توضح مستويات الصعوبة.',
      anim: 'incline_pushup',
      steps: ['ضع يديك على حافة ثابتة', 'ارجع بقدميك حتى يستقيم جسمك', 'انزل بصدرك نحو الحافة', 'ادفع للأعلى'],
      mistakes: ['سطح غير ثابت', 'هبوط الحوض'],
      stress: ['shoulder', 'elbow'],
      alternatives: ['ex_wall_pushup']),
  SeedEx('ex_scap_pull', 'سحب الكتف على العقلة', 'pull_up_bar', 'ظهر',
      'تعلّق والذراعان مستقيمتان، وارفع جسمك سنتيمترات قليلة بخفض الكتفين فقط دون ثني الكوعين.',
      'لقطة خلفية تُظهر حركة لوحي الكتف.',
      anim: 'scap_pull',
      steps: ['تعلّق والذراعان مستقيمتان', 'اخفض كتفيك بعيدًا عن أذنيك', 'يرتفع جسمك سنتيمترات قليلة', 'ارجع ببطء'],
      mistakes: ['ثني الكوعين', 'التأرجح'],
      stress: ['shoulder', 'wrist'],
      alternatives: ['ex_superman', 'ex_bird_dog']),
  SeedEx('ex_assisted_chinup', 'سحب بمساعدة القدمين (قبضة معكوسة)', 'pull_up_bar', 'ظهر وبايسبس',
      'مثل حركة الأحد، لكن الكفان باتجاهك وبعرض الكتفين.',
      'لقطة قريبة لاتجاه القبضة، ثم لقطة الكرسي.',
      anim: 'assisted_pullup',
      steps: ['امسك العقلة والكفان باتجاهك', 'قدماك على الكرسي', 'اسحب صدرك نحو العقلة', 'انزل ببطء في 3 ثوانٍ'],
      mistakes: ['الدفع بالقدمين أكثر من اللازم', 'رفع الكتفين للأذنين'],
      stress: ['shoulder', 'elbow', 'wrist'],
      alternatives: ['ex_superman', 'ex_bird_dog']),
  SeedEx('ex_hanging_knee', 'رفع الركب معلّقًا', 'pull_up_bar', 'جذع',
      'تعلّق وارفع ركبتيك نحو صدرك ببطء ودون تأرجح. البديل: رفع الركب استلقاءً.',
      'لقطة جانبية توضح التحكم ومنع التأرجح.',
      anim: 'hanging_knee',
      steps: ['تعلّق بثبات', 'ارفع ركبتيك نحو صدرك', 'توقف لحظة', 'انزل ببطء دون تأرجح'],
      mistakes: ['التأرجح', 'إسقاط الرجلين بسرعة'],
      stress: ['shoulder', 'wrist'],
      alternatives: ['ex_lying_knee']),
  SeedEx('ex_close_pushup', 'بوش أب ضيق على المقابض', 'push_up_handles', 'ترايسبس',
      'قرّب المقابض تحت صدرك، والكوعان ملاصقان للجسم ويتجهان للخلف. ابدأ على الركبتين أو مائلًا إن صعبت.',
      'لقطة علوية لمسافة المقابض، وجانبية للكوعين.',
      anim: 'close_pushup',
      steps: ['قرّب المقابض تحت صدرك', 'الكوعان ملاصقان للجسم', 'انزل ببطء', 'ادفع للأعلى'],
      mistakes: ['فتح الكوعين للخارج', 'هبوط الحوض'],
      stress: ['elbow', 'shoulder'],
      alternatives: ['ex_wall_pushup']),
  SeedEx('ex_superman', 'سوبرمان', 'bodyweight', 'أسفل الظهر',
      'على بطنك، ارفع ذراعيك وصدرك ورجليك قليلًا، واثبت ثانيتين ثم انزل.',
      'لقطة جانبية للارتفاع البسيط دون ثني الرقبة للخلف.',
      anim: 'superman',
      steps: ['استلقِ على بطنك والذراعان للأمام', 'ارفع ذراعيك وصدرك ورجليك قليلًا', 'اثبت ثانيتين', 'انزل ببطء'],
      mistakes: ['رفع الرأس للخلف', 'الارتفاع المبالغ فيه'],
      stress: ['lower_back'],
      alternatives: ['ex_bird_dog', 'ex_dead_bug']),
  // ---------------- سفلي B ----------------
  SeedEx('ex_jump_rope', 'فترات حبل القفز', 'jump_rope', 'كارديو',
      'قفزات صغيرة على مقدمة القدم والدوران من الرسغين، على أرض ليّنة وبحذاء مبطّن. إن أتعبت ركبتيك فامشِ سريعًا في المكان.',
      'لقطة جانبية لارتفاع القفزة (2–3 سم)، ولقطة قريبة للرسغين.',
      anim: 'jump_rope',
      steps: ['قف على أرض ليّنة وبحذاء مبطّن', 'أدر الحبل من الرسغين لا الكتفين', 'قفزات صغيرة 2–3 سم على مقدمة القدم', 'ارتح بين الجولات'],
      mistakes: ['القفز العالي', 'الهبوط على الكعب'],
      stress: ['knee', 'ankle'],
      alternatives: ['ex_march'],
      timed: true),
  SeedEx('ex_tempo_squat', 'سكوات بإيقاع بطيء', 'bodyweight', 'أرجل',
      '3 ثوانٍ نزول، وثانية توقف في الأسفل، ثم صعود عادي.',
      'لقطة جانبية مع عدّاد للإيقاع.',
      anim: 'tempo_squat',
      steps: ['نفس وقفة السكوات', 'انزل في 3 ثوانٍ', 'توقف ثانية في الأسفل', 'اصعد بسرعة عادية'],
      mistakes: ['الاستعجال في النزول', 'دخول الركب للداخل'],
      stress: ['knee'],
      alternatives: ['ex_box_squat', 'ex_glute_bridge']),
  SeedEx('ex_wall_sit', 'جلوس على الجدار', 'bodyweight', 'أرجل',
      'الظهر ملتصق بالجدار، والفخذان قريبان من مستوى الأرض قدر استطاعتك.',
      'لقطة جانبية لزاوية الركبة.',
      anim: 'wall_sit',
      steps: ['الصق ظهرك بالجدار', 'انزل حتى يقترب فخذاك من الأفق', 'الركبتان فوق الكاحلين', 'اثبت حتى ينتهي الوقت'],
      mistakes: ['الركب أمام أصابع القدم', 'حبس النفس'],
      stress: ['knee'],
      alternatives: ['ex_glute_bridge'],
      timed: true),
  SeedEx('ex_sl_bridge', 'جسر برجل واحدة', 'bodyweight', 'أرداف',
      'مثل جسر الأرداف مع رفع رجل واحدة ممدودة.',
      'لقطة جانبية لثبات الحوض دون ميل.',
      anim: 'single_bridge',
      steps: ['استلقِ كوضع جسر الأرداف', 'مد رجلًا واحدة', 'ادفع الحوض بالرجل الأخرى', 'انزل ببطء وبدّل'],
      mistakes: ['ميل الحوض لجهة', 'تقويس الظهر'],
      alternatives: ['ex_glute_bridge']),
  SeedEx('ex_side_plank', 'بلانك جانبي', 'bodyweight', 'جذع',
      'على الساعد، والجسم خط مستقيم جانبيًا. الأسهل: الركبتان على الأرض.',
      'لقطة أمامية للخط المستقيم من الرأس للقدم.',
      anim: 'side_plank',
      steps: ['استلقِ على جنبك والكوع تحت الكتف', 'ارفع الحوض حتى يستقيم جسمك', 'اثبت حتى ينتهي الوقت', 'بدّل الجهة'],
      mistakes: ['هبوط الحوض', 'الكوع بعيد عن الكتف'],
      stress: ['shoulder', 'elbow'],
      alternatives: ['ex_dead_bug'],
      timed: true),
  // ---------------- بدائل جديدة (0.3) ----------------
  SeedEx('ex_knee_pushup', 'بوش أب على الركبتين', 'push_up_handles', 'صدر',
      'مثل البوش أب على المقابض لكن الركبتان على الأرض. الجسم مستقيم من الرأس للركبة.',
      'لقطة جانبية لاستقامة الجسم من الرأس للركبة.',
      anim: 'knee_pushup',
      steps: ['المقبضان تحت كتفيك والركبتان على الأرض', 'استقم من الرأس للركبة', 'انزل ببطء', 'ادفع للأعلى'],
      mistakes: ['ثني الحوض للخلف', 'النزول السريع'],
      stress: ['shoulder', 'elbow', 'knee'],
      alternatives: ['ex_incline_pushup', 'ex_wall_pushup']),
  SeedEx('ex_wall_pushup', 'بوش أب على الجدار', 'bodyweight', 'صدر',
      'قف أمام الجدار وضع يديك عليه بعرض الكتفين، ثم انزل بصدرك نحوه وادفع. أسهل نسخة وألطفها على المفاصل.',
      'لقطة جانبية للمسافة عن الجدار.',
      anim: 'wall_pushup',
      steps: ['قف على بعد خطوة من الجدار', 'ضع يديك عليه بعرض الكتفين', 'انزل بصدرك نحو الجدار', 'ادفع للعودة'],
      mistakes: ['الوقوف قريبًا جدًا', 'هبوط الحوض'],
      stress: ['wrist'],
      alternatives: ['ex_dead_bug']),
  SeedEx('ex_box_squat', 'سكوات على الكرسي', 'bodyweight', 'أرجل',
      'اجلس على كرسي ثابت بتحكم ثم قم. الكرسي يحدد العمق ويخفف الضغط على الركبة.',
      'لقطة جانبية لملامسة الكرسي بخفة.',
      anim: 'box_squat',
      steps: ['قف أمام كرسي ثابت', 'انزل بالورك للخلف حتى تلمس الكرسي بخفة', 'لا ترتخِ على الكرسي', 'قم بدفع الأرض'],
      mistakes: ['السقوط على الكرسي', 'دخول الركب للداخل'],
      stress: ['knee'],
      alternatives: ['ex_glute_bridge']),
  SeedEx('ex_bird_dog', 'بيرد دوق', 'bodyweight', 'ظهر وجذع',
      'على اليدين والركبتين، مد ذراعًا والرجل المعاكسة حتى يستقيما مع الظهر، ثم بدّل.',
      'لقطة جانبية للظهر المستقيم.',
      anim: 'bird_dog',
      steps: ['على اليدين والركبتين', 'مد ذراعًا والرجل المعاكسة', 'اثبت ثانيتين والظهر مستقيم', 'ارجع وبدّل'],
      mistakes: ['تقويس الظهر', 'رفع الرجل أعلى من الظهر'],
      stress: ['wrist', 'knee'],
      alternatives: ['ex_superman', 'ex_dead_bug']),
  SeedEx('ex_march', 'مشي سريع في المكان', 'bodyweight', 'كارديو',
      'ارفع ركبتيك بالتناوب مع تحريك الذراعين. بديل لطيف لحبل القفز.',
      'لقطة جانبية لرفع الركبة.',
      anim: 'march',
      steps: ['قف مستقيمًا', 'ارفع ركبة ثم الأخرى بإيقاع سريع', 'حرّك ذراعيك مع الخطوات', 'حافظ على تنفس منتظم'],
      mistakes: ['الانحناء للأمام', 'الدق بالقدم على الأرض'],
      timed: true),
  SeedEx('ex_lying_knee', 'رفع الركب استلقاءً', 'bodyweight', 'جذع',
      'استلقِ على ظهرك وارفع ركبتيك نحو صدرك ببطء، ثم أنزل رجليك دون أن يرتفع أسفل ظهرك.',
      'لقطة جانبية لأسفل الظهر الملتصق بالأرض.',
      anim: 'lying_knee',
      steps: ['استلقِ والرجلان ممدودتان', 'الصق أسفل ظهرك بالأرض', 'اسحب ركبتيك نحو صدرك', 'أنزلهما ببطء'],
      mistakes: ['ارتفاع أسفل الظهر', 'الأرجحة'],
      alternatives: ['ex_dead_bug']),
  SeedEx('ex_good_morning', 'انحناء الورك (جود مورننق)', 'bodyweight', 'خلفية الفخذ',
      'اليدان خلف الرأس، ادفع الورك للخلف ومِل بجذعك للأمام والظهر مستقيم، ثم ارجع.',
      'لقطة جانبية للظهر المستقيم.',
      anim: 'good_morning',
      steps: ['اليدان خلف الرأس والركبتان مرتختان قليلًا', 'ادفع الورك للخلف', 'مِل للأمام والظهر مستقيم', 'ارجع بعصر المؤخرة'],
      mistakes: ['تقويس الظهر', 'ثني الركبتين كثيرًا'],
      stress: ['lower_back'],
      alternatives: ['ex_glute_bridge']),
  SeedEx('ex_calf_raise', 'رفع السمانة', 'bodyweight', 'سمانة',
      'قف وارتفع على مقدمة قدميك ببطء ثم انزل. امسك الجدار للتوازن.',
      'لقطة جانبية لارتفاع الكعبين.',
      anim: 'calf_raise',
      steps: ['قف قرب الجدار', 'ارتفع على مقدمة قدميك', 'اثبت ثانية', 'انزل ببطء'],
      mistakes: ['الاستعجال', 'ميل الجسم للأمام'],
      stress: ['ankle'],
      alternatives: ['ex_glute_bridge']),
];

/// خطوات الإحماء الموجّه (القسم 5 من الخطة).
class WarmStep {
  final String title, anim, hint;
  final int seconds;
  const WarmStep(this.title, this.anim, this.seconds, this.hint);
}

const warmupSteps = <WarmStep>[
  WarmStep('تدوير الرقبة والكتفين', 'joint_rolls', 45, 'دوائر بطيئة للرقبة ثم الكتفين للأمام والخلف'),
  WarmStep('دوائر الذراعين', 'arm_circles', 40, 'دوائر واسعة للأمام ثم للخلف'),
  WarmStep('دوائر الورك', 'hip_circles', 40, 'اليدان على الخصر ودوائر هادئة'),
  WarmStep('سكوات خفيف', 'squat', 50, '20 تكرارًا خفيفًا ونصف العمق'),
  WarmStep('بوش أب على الجدار', 'wall_pushup', 35, '10 تكرارات هادئة'),
  WarmStep('مشي سريع في المكان', 'march', 60, 'ارفع ركبتيك وحرّك ذراعيك'),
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

ExercisesCompanion _exCompanion(SeedEx e) {
  final m = seedMeta[e.id];
  return ExercisesCompanion.insert(
    id: e.id,
    name: e.name,
    equipment: e.equipment,
    muscleGroup: e.muscle,
    cues: Value(e.cues),
    videoHint: Value(e.hint),
    animKey: Value(e.anim),
    steps: Value(e.steps.join('\n')),
    mistakes: Value(e.mistakes.join('\n')),
    stress: Value(e.stress.join(',')),
    alternatives: Value(e.alternatives.join(',')),
    timed: Value(e.timed),
    imageKey: Value(m?.img ?? ''),
    muscles: Value(m?.primary.join(',') ?? ''),
    muscles2: Value(m?.secondary.join(',') ?? ''),
    category: Value(m?.category ?? 'strength'),
    level: Value(m?.level ?? 'beginner'),
    easier: Value(m?.easier ?? ''),
    harder: Value(m?.harder ?? ''),
    createdAt: const Value(0),
    updatedAt: const Value(0),
  );
}

ExercisesCompanion _libCompanion(LibEx e) => ExercisesCompanion.insert(
      id: e.id,
      name: e.name,
      equipment: e.equipment,
      muscleGroup: e.muscleAr,
      cues: Value(e.cue),
      animKey: Value(e.anim),
      steps: Value(e.steps.join('\n')),
      mistakes: Value(e.mistakes.join('\n')),
      stress: Value(e.stress.join(',')),
      timed: Value(e.timed),
      imageKey: Value(e.img),
      muscles: Value(e.primary.join(',')),
      muscles2: Value(e.secondary.join(',')),
      category: Value(e.category),
      level: Value(e.level),
      easier: Value(e.easier),
      harder: Value(e.harder),
      createdAt: const Value(0),
      updatedAt: const Value(0),
    );

/// كل حركات المكتبة (الأصلية + الجديدة) كما تُكتب في القاعدة.
List<ExercisesCompanion> allSeedCompanions() =>
    [for (final e in seedExercises) _exCompanion(e), for (final e in libraryExercises) _libCompanion(e)];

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
    for (final c in allSeedCompanions()) {
      b.insert(db.exercises, c);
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
  });
  await seedPlanRows(db, updatedAt: 0);
}

/// يكتب أيام الخطة الأصلية وحركاتها (تُستخدم في البداية وفي "إعادة الخطة الأصلية").
Future<void> seedPlanRows(AppDb db, {required int updatedAt}) async {
  await db.batch((b) {
    for (final (dayId, weekday, title, items) in seedDays) {
      b.insert(
          db.planDays,
          PlanDaysCompanion.insert(
            id: dayId,
            planId: 'plan_home_v1',
            weekday: weekday,
            title: title,
            deleted: const Value(false),
            createdAt: const Value(0),
            updatedAt: Value(updatedAt),
          ),
          mode: InsertMode.insertOrReplace);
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
              deleted: const Value(false),
              createdAt: const Value(0),
              updatedAt: Value(updatedAt),
            ),
            mode: InsertMode.insertOrReplace);
      }
    }
  });
}

/// ترقية من النسخة 1: يضيف الشرح والرسوم للحركات الموجودة ويضيف البدائل الجديدة،
/// دون لمس رابط المقطع أو أي تعديل منك.
/// ترقية: تضيف الحركات الناقصة وتحدّث بيانات الشرح والصور للحركات الأصلية،
/// مع الحفاظ على تعديلاتك (الاسم والتلميحات ورابط المقطع لا تتغير).
Future<void> seedV3(AppDb db) async {
  for (final c in allSeedCompanions()) {
    final id = c.id.value;
    final exists = await (db.select(db.exercises)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (exists == null) {
      await db.into(db.exercises).insert(c);
    } else {
      await (db.update(db.exercises)..where((t) => t.id.equals(id))).write(ExercisesCompanion(
        animKey: c.animKey,
        steps: exists.steps.isEmpty ? c.steps : const Value.absent(),
        mistakes: exists.mistakes.isEmpty ? c.mistakes : const Value.absent(),
        stress: exists.stress.isEmpty ? c.stress : const Value.absent(),
        alternatives: exists.alternatives.isEmpty ? c.alternatives : const Value.absent(),
        timed: c.timed,
        imageKey: c.imageKey,
        muscles: c.muscles,
        muscles2: c.muscles2,
        category: c.category,
        level: c.level,
        easier: c.easier,
        harder: c.harder,
      ));
    }
  }
}
