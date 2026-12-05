// عرض الحركة: صورتان حقيقيتان تتبدلان مثل GIF (بداية ونهاية الحركة)،
// وإن لم توجد صور نرجع للرسم المتحرك.
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/video.dart';
import '../data/db.dart';
import '../ui/theme.dart';
import 'figure.dart';

class ExerciseMedia extends StatefulWidget {
  final String imageKey, animKey;
  final double height;
  final bool playing;
  final double radius;
  const ExerciseMedia({
    super.key,
    required this.imageKey,
    required this.animKey,
    this.height = 200,
    this.playing = true,
    this.radius = 22,
    this.onVideo,
    this.showStage = true,
  });

  /// يكتب فوق الصورة "البداية" أو "النهاية" عشان تعرف وين أنت من الحركة.
  final bool showStage;

  /// إن أُعطي: يظهر زر تشغيل فوق الصورة يفتح مقطع الشرح.
  final VoidCallback? onVideo;

  @override
  State<ExerciseMedia> createState() => _ExerciseMediaState();
}

class _ExerciseMediaState extends State<ExerciseMedia> {
  int _frame = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant ExerciseMedia old) {
    super.didUpdateWidget(old);
    if (old.playing != widget.playing || old.imageKey != widget.imageKey) _sync();
  }

  void _sync() {
    _t?.cancel();
    if (widget.playing && widget.imageKey.isNotEmpty) {
      _t = Timer.periodic(const Duration(milliseconds: 1300), (_) {
        if (mounted) setState(() => _frame = 1 - _frame);
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (widget.imageKey.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(child: ExerciseFigure(animKey: widget.animKey, size: widget.height, playing: widget.playing)),
      );
    }
    Widget img(int n) => Image.asset(
          'assets/ex/${widget.imageKey}_$n.jpg',
          key: ValueKey('${widget.imageKey}_$n'),
          height: widget.height,
          width: double.infinity,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) =>
              Center(child: ExerciseFigure(animKey: widget.animKey, size: widget.height, playing: widget.playing)),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: Container(
        height: widget.height,
        color: c.card,
        child: Stack(fit: StackFit.expand, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 550),
            switchInCurve: Curves.easeInOut,
            switchOutCurve: Curves.easeInOut,
            child: img(_frame),
          ),
          if (widget.showStage)
            PositionedDirectional(
              top: 10,
              start: 10,
              child: IgnorePointer(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    key: ValueKey(_frame),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: (_frame == 0 ? const Color(0xFF0066CC) : const Color(0xFF34C759)).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(16)),
                    child: Text(_frame == 0 ? '١  البداية' : '٢  النهاية',
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ),
          if (widget.onVideo != null)
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: widget.onVideo),
              ),
            ),
          if (widget.onVideo != null)
            PositionedDirectional(
              bottom: 12,
              start: 12,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.62), borderRadius: BorderRadius.circular(20)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.smart_display_rounded, color: Colors.white, size: 22),
                    SizedBox(width: 6),
                    Text('مقطع يوتيوب', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// رابط صورة مصغّرة من مقطع يوتيوب (لقطة حقيقية من الحركة).
String ytThumb(String id) => 'https://i.ytimg.com/vi/$id/hqdefault.jpg';

/// صورة مصغّرة ثابتة (للقوائم): صورة الحركة، أو لقطة من مقطعها، أو الرسم.
class ExerciseThumb extends StatelessWidget {
  final String imageKey, animKey;
  final String? videoId;
  final double size;
  const ExerciseThumb({super.key, required this.imageKey, required this.animKey, this.videoId, this.size = 64});
  ExerciseThumb.of(Exercise e, {super.key, this.size = 64})
      : imageKey = e.imageKey,
        animKey = e.animKey,
        videoId = videoIdFor(e);

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget figure() => ExerciseFigure(animKey: animKey, size: size, playing: false);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: size,
        height: size,
        color: c.cardStrong,
        child: imageKey.isNotEmpty
            ? Image.asset('assets/ex/${imageKey}_1.jpg',
                fit: BoxFit.cover, cacheWidth: (size * 3).round(), errorBuilder: (_, __, ___) => figure())
            : videoId != null
                ? Image.network(ytThumb(videoId!),
                    fit: BoxFit.cover,
                    cacheWidth: (size * 4).round(),
                    errorBuilder: (_, __, ___) => figure())
                : figure(),
      ),
    );
  }
}
