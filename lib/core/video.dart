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

/// نص البحث في يوتيوب لحركة.
String videoQueryFor(Exercise e) {
  if (e.isCustom || !e.id.startsWith('ex_')) return 'طريقة أداء تمرين ${e.name}';
  final en = _names[e.id] ?? e.id.substring(3).replaceAll('_', ' ');
  return 'how to do $en proper form';
}

Uri videoUriFor(Exercise e) {
  final own = e.videoUrl;
  if (own != null && own.trim().isNotEmpty) return Uri.parse(own.trim());
  return Uri.https('www.youtube.com', '/results', {'search_query': videoQueryFor(e)});
}

Future<bool> openExerciseVideo(Exercise e) async {
  try {
    return await launchUrl(videoUriFor(e), mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
