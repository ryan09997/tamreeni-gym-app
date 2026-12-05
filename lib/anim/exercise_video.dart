// شرح الحركة داخل التطبيق.
// الأساس: صورتان حقيقيتان (بداية الحركة ونهايتها) تتبدلان مثل GIF، تشتغل بلا نت ولا تتعطل.
// يوتيوب صار اختياري: زر "مقطع يوتيوب" يفتح صفحة داخل التطبيق فيها المقطع بالصوت،
// ولو المقطع المقترح غلط تقدر تبحث عن غيره وتثبّته.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../core/video.dart';
import '../data/db.dart';
import '../ui/theme.dart';
import '../widgets/common.dart';
import 'media.dart';

/// هل يقدر هذا الجهاز يشغّل المقطع داخل التطبيق؟
bool get inAppVideoSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// عرض الحركة: صور متحركة + زر مقطع يوتيوب.
class ExerciseVideo extends StatelessWidget {
  final Exercise exercise;
  final double height;
  final bool playing;
  final AppDb? db;
  const ExerciseVideo({super.key, required this.exercise, this.height = 240, this.playing = true, this.db});

  @override
  Widget build(BuildContext context) => ExerciseMedia(
        imageKey: exercise.imageKey,
        animKey: exercise.animKey,
        height: height,
        playing: playing,
        onVideo: () => openVideoPage(context, exercise, db: db),
      );
}

Future<void> openVideoPage(BuildContext context, Exercise e, {AppDb? db}) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => VideoPage(exercise: e, db: db), fullscreenDialog: true));

/// نافذة لصق رابط مقطع تفضّله. ترجع الرابط الجديد (أو '' لو انمسح) أو null لو ألغيت.
Future<String?> askVideoUrl(BuildContext context, AppDb db, Exercise e, {String? current}) async {
  final ctrl = TextEditingController(text: current ?? e.videoUrl ?? '');
  final url = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('ألصق رابط المقطع'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('من يوتيوب: اضغط "مشاركة" ثم "نسخ الرابط" وألصقه هنا.'),
        const SizedBox(height: 10),
        TextField(
            controller: ctrl,
            textDirection: TextDirection.ltr,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(hintText: 'https://youtu.be/...')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(d, ctrl.text.trim()), child: const Text('حفظ')),
      ],
    ),
  );
  if (url == null) return null;
  await db.setVideoUrl(e.id, url.isEmpty ? null : url);
  return url;
}

class VideoPage extends StatefulWidget {
  final Exercise exercise;
  final AppDb? db;
  const VideoPage({super.key, required this.exercise, this.db});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  YoutubePlayerController? _c;
  String? _id;
  String? _pinned;

  @override
  void initState() {
    super.initState();
    _pinned = widget.exercise.videoUrl;
    _id = youtubeIdFromUrl(_pinned) ?? exerciseVideos[widget.exercise.id];
    _make();
  }

  void _make() {
    _c?.close();
    _c = null;
    if (!inAppVideoSupported || _id == null) return;
    _c = YoutubePlayerController.fromVideoId(
      videoId: _id!,
      autoPlay: false,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: true,
        strictRelatedVideos: true,
        playsInline: true,
        origin: 'https://www.youtube.com',
        interfaceLanguage: 'ar',
      ),
    );
  }

  @override
  void dispose() {
    _c?.close();
    super.dispose();
  }

  Future<void> _pin() async {
    final db = widget.db;
    if (db == null) return;
    final url = await askVideoUrl(context, db, widget.exercise, current: _pinned);
    if (url == null || !mounted) return;
    setState(() {
      _pinned = url.isEmpty ? null : url;
      _id = youtubeIdFromUrl(_pinned) ?? exerciseVideos[widget.exercise.id];
      _make();
    });
    toast(context, url.isEmpty ? 'رجعنا للمقطع المقترح' : 'تم تثبيت مقطعك لهذه الحركة');
  }

  Future<void> _open(Uri u) async {
    final ok = await openUri(u);
    if (!ok && mounted) toast(context, 'ما قدرت أفتح يوتيوب. تأكد من الإنترنت.');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final e = widget.exercise;
    final own = _pinned != null && _pinned!.trim().isNotEmpty;
    Widget player;
    if (_c != null) {
      player = ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: YoutubePlayer(controller: _c!, aspectRatio: 16 / 9, backgroundColor: Colors.black),
      );
    } else {
      player = Container(
        height: 200,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(18)),
        child: Text(
          _id == null
              ? 'ما فيه مقطع لهذه الحركة بعد. ابحث في يوتيوب وثبّت اللي يعجبك.'
              : 'المقطع يشتغل داخل التطبيق في الجوال. هنا افتحه في يوتيوب.',
          textAlign: TextAlign.center,
          style: context.t.bodyLarge,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(e.name)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        player,
        const SizedBox(height: 14),
        Text(
          own
              ? 'هذا المقطع اللي ثبّته أنت.'
              : 'هذا مقطع مقترح ولم يُراجع بالعين. اضغط تشغيل. لو ما يطابق الحركة، ابحث عن غيره وثبّته.',
          style: context.t.bodyMedium?.copyWith(color: c.inkMuted),
        ),
        const SizedBox(height: 16),
        if (_id != null && !inAppVideoSupported) ...[
          BigButton(
            label: 'افتح المقطع في يوتيوب',
            icon: Icons.open_in_new_rounded,
            onPressed: () => _open(Uri.https('www.youtube.com', '/watch', {'v': _id!})),
          ),
          const SizedBox(height: 10),
        ],
        BigButton(
          label: 'ابحث عن مقطع ثاني في يوتيوب',
          icon: Icons.search_rounded,
          secondary: true,
          onPressed: () => _open(videoSearchUriFor(e)),
        ),
        if (widget.db != null) ...[
          const SizedBox(height: 10),
          BigButton(
            label: own ? 'غيّر مقطعي المثبّت' : 'ألصق رابط مقطع يعجبك',
            icon: Icons.link_rounded,
            secondary: true,
            onPressed: _pin,
          ),
        ],
      ]),
    );
  }
}
