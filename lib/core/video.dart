// مقاطع شرح التمارين: نفتح مقطعًا حقيقيًا من يوتيوب لكل حركة.
// إن حفظ المستخدم رابطًا خاصًا للحركة نفتحه هو، وإلا نبحث في يوتيوب باسم الحركة.
import 'package:url_launcher/url_launcher.dart';

import '../data/db.dart';

/// أسماء إنجليزية دقيقة لبعض المعرّفات المختصرة (تعطي نتائج بحث أوضح).
const _names = {
  'ex_sl_bridge': 'single leg glute bridge',
  'ex_sl_rdl': 'single leg romanian deadlift bodyweight',
  'ex_lying_knee': 'lying knee raise',
  'ex_hanging_knee': 'hanging knee raise',
  'ex_march': 'march in place',
  'ex_scap_pull': 'scapular pull up',
  'ex_vacuum': 'stomach vacuum',
  'ex_worlds_greatest': 'worlds greatest stretch',
  'ex_pushup_handles': 'push up with push up handles',
  'ex_elbow_knee': 'standing elbow to knee',
  'ex_dead_hang': 'dead hang',
  'ex_tempo_squat': 'tempo bodyweight squat',
  'ex_box_squat': 'bodyweight box squat',
  'ex_close_pushup': 'close grip push up',
  'ex_jump_rope': 'jump rope basic bounce for beginners',
  'ex_high_skip': 'high knees',
  'ex_bench_dips': 'bench dips',
  'ex_spider_crawl': 'spiderman crawl',
  'ex_rocket_jump': 'rocket jump',
  'ex_star_jump': 'star jump',
  'ex_bicycle': 'bicycle crunch',
  'ex_cross_crunch': 'cross body crunch',
  'ex_pushup_side_plank': 'push up to side plank',
};

/// مقطع يوتيوب مختار لكل حركة (غالبًا Shorts قصيرة توضّح الأداء).
/// اختيرت بالبحث في عناوين يوتيوب، ولم تُشاهد كلها؛ يقدر المستخدم يثبّت مقطعًا بديلًا.
const exerciseVideos = <String, String>{
  'ex_assisted_chinup': '6tyh8iJ3f2Q',
  'ex_assisted_pullup': 'Jm3tjO86cbE',
  'ex_bench_dips': '4ua3MzaU0QU',
  'ex_bicycle': 'aOpnaUKT8I0',
  'ex_bird_dog': 'YzPBmDDMWvo',
  'ex_box_squat': 'mz-NTNW1sm0',
  'ex_butt_kick': 'q1Z_tTeXCVE',
  'ex_calf_raise': 'XiRzKM1_ooc',
  'ex_calf_stretch': 'YTYQo4WvJHA',
  'ex_cat_cow': 'rbuptYr2CGM',
  'ex_childs_pose': 'vxI75QzJouE',
  'ex_close_pushup': 'xTq_gg8F9Gs',
  'ex_cross_crunch': 'r_0zA8CliOY',
  'ex_crunch': '-HeUSeZA9dg',
  'ex_dead_bug': 'rLwILN9NTlY',
  'ex_dead_hang': 'bDSqVe4b9pA',
  'ex_decline_pushup': 'x3XztsyxHp4',
  'ex_elbow_knee': '81oQEFMZaVE',
  'ex_glute_bridge': 'omXcDmLBtzc',
  'ex_glute_kickback': 'KEaLf6QraWU',
  'ex_glute_stretch': '4y4e-bJolHs',
  'ex_good_morning': '47xDJjms6ek',
  'ex_hanging_knee': 'IHOFHNWn0_M',
  'ex_hanging_leg_raise': '0wSUjj5j1xo',
  'ex_hanging_pike': 'wVRlRmGsZ2w',
  'ex_heel_touch': 'RzaD0I3yeKY',
  'ex_high_skip': '4UI6gqphvNc',
  'ex_hip_flexor': 'V01aVqxOhbU',
  'ex_inchworm': '1hu_Mrb_PLA',
  'ex_incline_pushup': '0AcEEQ65Sgo',
  'ex_jackknife': 'BTdZ94wIiXA',
  'ex_jump_rope': 'WA1xNoWA7yA',
  'ex_jump_squat': '7YmTUHr6q-o',
  'ex_knee_pushup': '7-l4p6qn-ZU',
  'ex_lying_knee': 'yElNV4L37LI',
  'ex_march': 'sLjB2hey-r4',
  'ex_mountain_climber': 'DdDyAdYZOMw',
  'ex_negative_pullup': 't3bmQdWTbA4',
  'ex_oblique_crunch': '5okBao1CTlo',
  'ex_pike_pushup': 'shEnAXgc9y4',
  'ex_plank': 'DA4GVdjoczs',
  'ex_plyo_pushup': '12riutch7cI',
  'ex_pushup_handles': 'cYgwZi7S7NU',
  'ex_pushup_side_plank': 'xnRAinauavA',
  'ex_reverse_crunch': '2BnImdntetA',
  'ex_reverse_lunge': 'X0ebejGKd68',
  'ex_rocket_jump': 'WHCEJP93Xj0',
  'ex_russian_twist': 'wJrP-5ex8EA',
  'ex_scap_pull': 'mrM1UaOGM_k',
  'ex_scissor_jump': 'oodMwphArkc',
  'ex_shoulder_stretch': 'aIq0fLi8iak',
  'ex_shoulder_tap': 'y_U2llIwJKM',
  'ex_side_leg_raise': 'INdCOr0c_LI',
  'ex_side_plank': 'V2cUr7zG4hw',
  'ex_situp': 'Fn3_KmmWyJk',
  'ex_skater': 'GUiZb0uROnE',
  'ex_sl_bridge': '9MmRVRSevzc',
  'ex_sl_rdl': 'DPFnfAUCvTA',
  'ex_spider_crawl': 'sRNXQgiRhf0',
  'ex_spinal_twist': 'lyhWPzuGUHc',
  'ex_split_jump': 'x3avm4QPINk',
  'ex_split_squat': 'REflwhg0jNs',
  'ex_squat': 'H9GIaOK2vBc',
  'ex_star_jump': 'CFGxC6aZPow',
  'ex_superman': 'uexOGyxLr7E',
  'ex_tempo_squat': 'mmb618X9Ieg',
  'ex_triceps_stretch': '_IOHtPSYGbk',
  'ex_tuck_crunch': 'hc13aOjMysU',
  'ex_tuck_jump': '-bnJGikRGsM',
  'ex_vacuum': 'jgKDHaKRCdU',
  'ex_walking_lunge': 'QSl2G4Mn53Q',
  'ex_wall_pushup': 'QlJjC9oIFw0',
  'ex_wall_sit': 'rADSuFlr1gE',
  'ex_worlds_greatest': 'DSoTOsAgbjg',
};

final _idRe = RegExp(r'(?:youtu\.be/|v=|/shorts/|/embed/|/live/)([A-Za-z0-9_-]{11})');

/// معرّف مقطع يوتيوب من رابط (أو null).
String? youtubeIdFromUrl(String? url) {
  if (url == null) return null;
  final u = url.trim();
  if (RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(u)) return u;
  return _idRe.firstMatch(u)?.group(1);
}

/// المقطع اللي يشتغل داخل التطبيق: المثبّت من المستخدم أولًا ثم المختار.
String? videoIdFor(Exercise e) => youtubeIdFromUrl(e.videoUrl) ?? exerciseVideos[e.id];

/// نص البحث في يوتيوب لحركة.
String videoQueryFor(Exercise e) {
  if (e.isCustom || !e.id.startsWith('ex_')) return 'طريقة أداء تمرين ${e.name}';
  final en = _names[e.id] ?? e.id.substring(3).replaceAll('_', ' ');
  return 'how to do $en proper form';
}

Uri videoUriFor(Exercise e) {
  final own = e.videoUrl;
  if (own != null && own.trim().isNotEmpty) return Uri.parse(own.trim());
  final id = exerciseVideos[e.id];
  if (id != null) return Uri.https('www.youtube.com', '/watch', {'v': id});
  return Uri.https('www.youtube.com', '/results', {'search_query': videoQueryFor(e)});
}

/// بحث يوتيوب عن الحركة (لما يكون المقطع المقترح غلط).
Uri videoSearchUriFor(Exercise e) =>
    Uri.https('www.youtube.com', '/results', {'search_query': videoQueryFor(e)});

Future<bool> openUri(Uri u) async {
  try {
    return await launchUrl(u, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<bool> openExerciseVideo(Exercise e) async {
  try {
    return await launchUrl(videoUriFor(e), mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
