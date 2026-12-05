// أصوات خفيفة مولّدة (assets/sounds) واهتزاز بسيط. أي فشل في الصوت يُتجاهل بهدوء.
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

enum Sfx { tick, go, done, finish, tap }

class Sound {
  static bool enabled = true;
  static final Map<Sfx, AudioPlayer> _players = {};

  static Future<void> play(Sfx s) async {
    if (!enabled) return;
    try {
      final player = _players.putIfAbsent(s, () {
        final p = AudioPlayer();
        p.setReleaseMode(ReleaseMode.stop);
        return p;
      });
      await player.stop();
      await player.play(AssetSource('sounds/${s.name}.wav'), volume: 0.8);
    } catch (_) {}
  }

  static void haptic([bool strong = false]) {
    try {
      strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
    } catch (_) {}
  }
}
