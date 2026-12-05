// مقطع الحركة داخل التطبيق.
// القاعدة: ما يظهر مربع أسود أبدًا. نعرض صورة الحركة أولًا، ونشغّل مقطع يوتيوب تحتها،
// ولما يبدأ المقطع فعلًا تختفي الصورة. لو ما اشتغل خلال ثوانٍ يظهر زر واضح يشغّله أو يفتحه.
import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../core/video.dart';
import '../data/db.dart';
import 'figure.dart';
import 'media.dart';

/// هل يقدر هذا الجهاز يشغّل المقطع داخل التطبيق؟
bool get inAppVideoSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

class ExerciseVideo extends StatefulWidget {
  final Exercise exercise;
  final double height;
  final bool playing;
  const ExerciseVideo({super.key, required this.exercise, this.height = 240, this.playing = true});

  @override
  State<ExerciseVideo> createState() => _ExerciseVideoState();
}

enum _V { loading, playing, stuck, failed }

class _ExerciseVideoState extends State<ExerciseVideo> {
  YoutubePlayerController? _c;
  StreamSubscription? _sub;
  Timer? _watchdog;
  String? _id;
  _V _state = _V.loading;

  @override
  void initState() {
    super.initState();
    _id = videoIdFor(widget.exercise);
    _start();
  }

  @override
  void didUpdateWidget(covariant ExerciseVideo old) {
    super.didUpdateWidget(old);
    final id = videoIdFor(widget.exercise);
    if (id != _id) {
      _id = id;
      _state = _V.loading;
      if (id != null && _c != null) {
        _c!.loadVideoById(videoId: id);
        _arm();
      } else {
        _start();
      }
      setState(() {});
    } else if (old.playing != widget.playing && _c != null && _state == _V.playing) {
      widget.playing ? _c!.playVideo() : _c!.pauseVideo();
    }
  }

  void _arm() {
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: 9), () {
      if (mounted && _state == _V.loading) setState(() => _state = _V.stuck);
    });
  }

  void _start() {
    if (!inAppVideoSupported || _id == null || _c != null) return;
    final c = YoutubePlayerController.fromVideoId(
      videoId: _id!,
      autoPlay: true,
      params: const YoutubePlayerParams(
        mute: true,
        showControls: false,
        showFullscreenButton: false,
        strictRelatedVideos: true,
        playsInline: true,
        enableCaption: false,
        showVideoAnnotations: false,
        privacyEnhancedMode: false,
        origin: 'https://www.youtube.com',
        interfaceLanguage: 'ar',
      ),
    );
    _sub = c.stream.listen((v) {
      if (!mounted) return;
      if (v.error != YoutubeError.none) {
        if (_state != _V.failed) setState(() => _state = _V.failed);
      } else if (v.playerState == PlayerState.playing) {
        if (_state != _V.playing) setState(() => _state = _V.playing);
      } else if (v.playerState == PlayerState.ended) {
        c.seekTo(seconds: 0, allowSeekAhead: true); // يعيد نفسه مثل GIF
        c.playVideo();
      }
    });
    _c = c;
    _arm();
  }

  void _tapPlay() {
    if (_c == null || _state == _V.failed) {
      openExerciseVideo(widget.exercise);
      return;
    }
    setState(() => _state = _V.loading);
    _c!.playVideo();
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: 6), () {
      if (mounted && _state == _V.loading) setState(() => _state = _V.failed);
    });
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    _sub?.cancel();
    _c?.close();
    super.dispose();
  }

  Widget _still() {
    final e = widget.exercise;
    if (e.imageKey.isNotEmpty) {
      return ExerciseMedia(
          imageKey: e.imageKey, animKey: e.animKey, height: widget.height, playing: widget.playing, radius: 0);
    }
    Widget fig() => Center(child: ExerciseFigure(animKey: e.animKey, size: widget.height * 0.8, playing: widget.playing));
    if (_id == null) return fig();
    return Image.network(ytThumb(_id!),
        fit: BoxFit.cover, height: widget.height, width: double.infinity, errorBuilder: (_, __, ___) => fig());
  }

  @override
  Widget build(BuildContext context) {
    final showVideo = _c != null;
    final covered = !showVideo || _state != _V.playing;
    final (label, icon) = switch (_state) {
      _ when !showVideo => ('شاهد الفيديو', Icons.play_circle_fill_rounded),
      _V.loading => ('يحمّل المقطع…', null),
      _V.stuck => ('اضغط لتشغيل المقطع', Icons.play_circle_fill_rounded),
      _V.failed => ('افتح المقطع في يوتيوب', Icons.open_in_new_rounded),
      _V.playing => ('', null),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: widget.height,
        color: Colors.black,
        child: Stack(fit: StackFit.expand, children: [
          if (showVideo)
            Center(
              child: YoutubePlayer(
                controller: _c!,
                aspectRatio: 16 / 9,
                backgroundColor: Colors.black,
                autoFullScreen: false,
                enableFullScreenOnVerticalDrag: false,
              ),
            ),
          // الغطاء: صورة الحركة حتى يبدأ المقطع فعلًا
          IgnorePointer(
            ignoring: !covered,
            child: AnimatedOpacity(
              opacity: covered ? 1 : 0,
              duration: const Duration(milliseconds: 350),
              child: GestureDetector(onTap: _tapPlay, child: ColoredBox(color: Colors.black, child: _still())),
            ),
          ),
          if (covered)
            PositionedDirectional(
              bottom: 12,
              start: 12,
              child: GestureDetector(
                onTap: _tapPlay,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                  decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(22)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (icon == null)
                      const SizedBox(
                          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    else
                      Icon(icon, color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    Text(label, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          if (!covered)
            PositionedDirectional(
              top: 10,
              end: 10,
              child: GestureDetector(
                onTap: () => openExerciseVideo(widget.exercise),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
                  child: const Icon(Icons.open_in_full_rounded, color: Colors.white, size: 20),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
