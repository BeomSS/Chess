import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Contract for offline Chess sound effects.
abstract class SoundService {
  Future<void> playMove();
  Future<void> playCapture();
  Future<void> playCastle();
  Future<void> playCheck();
  Future<void> playPromote();
  Future<void> playWin();
  Future<void> playLose();
  Future<void> playDraw();
  Future<void> playIllegal();
  void dispose();
}

/// Offline asset-backed sound service using `audioplayers`.
///
/// Follows iOS audio-session stability rules:
/// - Never blocks `runApp()`; configures audio context asynchronously.
/// - Uses `AVAudioSessionCategory.playback` + `mixWithOthers` (avoiding the
///   iOS assertion failure of `ambient` + `mixWithOthers` and audible even on
///   hardware silent switch).
/// - Isolates `setAudioContext` and player pool initialization in separate
///   `try/catch` blocks so audio failures can never break gameplay.
class AudioPlayerSoundService implements SoundService {
  AudioPlayerSoundService() {
    unawaited(_initAsync());
  }

  AudioPlayer? _movePlayer;
  AudioPlayer? _effectPlayer;
  bool _disposed = false;

  Future<void> _initAsync() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            audioMode: AndroidAudioMode.normal,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    } catch (_) {
      // Ignore context configuration failures on unsupported platforms/tests.
    }

    if (_disposed) return;

    try {
      _movePlayer = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _effectPlayer = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
    } catch (_) {
      _movePlayer = null;
      _effectPlayer = null;
    }
  }

  @override
  Future<void> playMove() => _safePlay(
        _movePlayer,
        'sounds/piece_move.wav',
        volume: 0.9,
      );

  @override
  Future<void> playCapture() => _safePlay(
        _movePlayer,
        'sounds/piece_capture.wav',
        volume: 0.92,
      );

  @override
  Future<void> playCastle() => _safePlay(
        _movePlayer,
        'sounds/piece_castle.wav',
        volume: 0.9,
      );

  @override
  Future<void> playCheck() => _safePlay(
        _effectPlayer,
        'sounds/check_alert.wav',
        volume: 0.85,
      );

  @override
  Future<void> playPromote() => _safePlay(
        _effectPlayer,
        'sounds/promote.wav',
        volume: 0.8,
      );

  @override
  Future<void> playWin() => _safePlay(
        _effectPlayer,
        'sounds/win_chime.wav',
        volume: 0.78,
      );

  @override
  Future<void> playLose() => _safePlay(
        _effectPlayer,
        'sounds/lose_tone.wav',
        volume: 0.72,
      );

  @override
  Future<void> playDraw() => _safePlay(
        _effectPlayer,
        'sounds/draw_tone.wav',
        volume: 0.72,
      );

  @override
  Future<void> playIllegal() => _safePlay(
        _effectPlayer,
        'sounds/illegal_tap.wav',
        volume: 0.72,
      );

  Future<void> _safePlay(
    AudioPlayer? player,
    String assetPath, {
    required double volume,
  }) async {
    if (_disposed || player == null) return;
    try {
      await player.stop();
      await player.setVolume(volume);
      await player.play(AssetSource(assetPath));
    } catch (_) {
      // Never block gameplay if audio subsystem is unavailable.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _movePlayer?.dispose();
    _effectPlayer?.dispose();
    _movePlayer = null;
    _effectPlayer = null;
  }
}

/// Silent no-op sound service for deterministic widget tests.
class SilentSoundService implements SoundService {
  const SilentSoundService();

  @override
  Future<void> playMove() async {}

  @override
  Future<void> playCapture() async {}

  @override
  Future<void> playCastle() async {}

  @override
  Future<void> playCheck() async {}

  @override
  Future<void> playPromote() async {}

  @override
  Future<void> playWin() async {}

  @override
  Future<void> playLose() async {}

  @override
  Future<void> playDraw() async {}

  @override
  Future<void> playIllegal() async {}

  @override
  void dispose() {}
}
