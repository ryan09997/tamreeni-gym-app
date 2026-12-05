// مقطع الحركة داخل التطبيق: فيديو يوتيوب يشتغل تلقائيًا بدون صوت ويعيد نفسه،
// بجانب المؤقت. على ويندوز أو عند تعذّر المقطع نعرض الصور مع زر يفتح يوتيوب.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../core/video.dart';
import '../data/db.dart';
import 'media.dart';

/// هل يقدر هذا الجهاز يشغّل المقطع داخل التطبيق؟
bool get inAppVideoSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// تعطيل المشغّل (للاختبارات واللقطات).
bool disableInAppVideo = false;

class ExerciseVideo extends StatefulWidget {
  final Exercise exercise;
  final double height;
  final bool playing;
  const ExerciseVideo({super.key, required this.exercise, this.height = 240, this.playing = true});

  @override
  State<ExerciseVideo> createState() => _ExerciseVideoState();
}

class _ExerciseVideoState extends State<ExerciseVideo> {
  YoutubePlayerController? _c;
  String? _id;
  bool _failed = false;

  bool get _useVideo => inAppVideoSupported && !disableInAppVideo && _id != null && !_failed;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  @override
  void didUpdateWidget(covariant ExerciseVideo old) {
    super.didUpdateWidget(old);
    final id = videoIdFor(widget.exercise);
    if (id != _id) {
      _id = id;
      _failed = false;
      if (id != null && _c != null) {
        _c!.loadVideoById(videoId: id);
      } else {
        _setup();
      }
      setState(() {});
    } else if (old.playing != widget.playing && _c != null) {
      widget.playing ? _c!.playVideo() : _c!.pauseVideo();
    }
  }

  void _setup() {
    _id = videoIdFor(widget.exercise);
    if (!inAppVideoSupported || disableInAppVideo || _id == null || _c != null) return;
    final c = YoutubePlayerController.fromVideoId(
      videoId: _id!,
      autoPlay: true,
      params: const YoutubePlayerParams(
        mute: true,
        showControls: true,
        showFullscreenButton: true,
        strictRelatedVideos: true,
        playsInline: true,
        enableCaption: false,
        showVideoAnnotations: false,
        interfaceLanguage: 'ar',
      ),
    );
    c.listen((v) {
      if (!mounted) return;
      if (v.error != YoutubeError.none && !_failed) {
        setState(() => _failed = true);
      } else if (v.playerState == PlayerState.ended) {
        // تكرار المقطع مثل GIF
        c.seekTo(seconds: 0, allowSeekAhead: true);
        c.playVideo();
      }
    });
    _c = c;
  }

  @override
  void dispose() {
    _c?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    if (!_useVideo) {
      return ExerciseMedia(
        imageKey: e.imageKey,
        animKey: e.animKey,
        height: widget.height,
        playing: widget.playing,
        onVideo: () => openExerciseVideo(e),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: widget.height,
        color: Colors.black,
        alignment: Alignment.center,
        child: YoutubePlayer(
          controller: _c!,
          aspectRatio: 16 / 9,
          backgroundColor: Colors.black,
          autoFullScreen: false,
          enableFullScreenOnVerticalDrag: false,
        ),
      ),
    );
  }
}
