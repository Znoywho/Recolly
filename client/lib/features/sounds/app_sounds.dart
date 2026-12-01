import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short sound effects bundled in `assets/sounds/`.
///
/// Sounds mix with other apps' audio, so the user's music keeps playing.
/// Playback errors are logged and never break the UI.
class AppSounds {
  AppSounds._();

  /// Off in widget tests, where there is no audio plugin.
  static bool enabled =
      kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST');

  static final AudioContext _mixContext = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  // Created on first use only, so tests never touch the plugin.
  static final AudioPlayer _start = AudioPlayer(playerId: 'start');
  static final AudioPlayer _hooray = AudioPlayer(playerId: 'hooray');

  /// Intro sound that plays alongside the splash animation.
  static Future<void> playStart() async {
    if (!enabled) return; // check before touching the player
    await _play(_start, 'sounds/start.wav');
  }

  /// Fades the intro sound out, e.g. when the splash hands off.
  static Future<void> fadeOutStart({
    Duration duration = const Duration(milliseconds: 600),
  }) async {
    if (!enabled) return;
    try {
      const steps = 10;
      for (var i = steps - 1; i >= 0; i--) {
        await _start.setVolume(i / steps);
        await Future<void>.delayed(duration ~/ steps);
      }
      await _start.stop();
      await _start.setVolume(1);
    } catch (e) {
      debugPrint('AppSounds: could not fade out start sound: $e');
    }
  }

  /// Cheer played when the user taps the quote on the Today screen.
  static Future<void> playHooray() async {
    if (!enabled) return;
    try {
      await _hooray.stop(); // restart if tapped again quickly
    } catch (_) {}
    await _play(_hooray, 'sounds/horray.wav');
  }

  static Future<void> _play(AudioPlayer player, String asset) async {
    if (!enabled) return;
    try {
      await player.setAudioContext(_mixContext);
      await player.play(AssetSource(asset));
    } catch (e) {
      debugPrint('AppSounds: could not play $asset: $e');
    }
  }
}
