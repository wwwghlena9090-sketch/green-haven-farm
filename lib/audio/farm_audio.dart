import 'package:flutter/services.dart';

/// Offline low-latency audio bridge backed by Android SoundPool + MediaPlayer.
class FarmAudio {
  FarmAudio._();

  static final FarmAudio instance = FarmAudio._();
  static const MethodChannel _channel = MethodChannel('green_haven/audio');

  bool _initialized = false;
  bool _bgmStarted = false;
  bool musicMuted = false;
  bool sfxMuted = false;

  static const List<String> _sfxNames = [
    'sfx_tap',
    'sfx_ui_click',
    'sfx_step_grass',
    'sfx_tree_rustle',
    'sfx_water_splash',
    'sfx_bell_chime',
    'sfx_start_fanfare',
  ];

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    for (final name in _sfxNames) {
      try {
        await _channel.invokeMethod('preloadSfx', {'name': name});
      } catch (_) {}
    }
  }

  Future<void> startBgm() async {
    if (_bgmStarted) return;
    _bgmStarted = true;
    try {
      await _channel.invokeMethod('startBgm', {
        'asset': 'assets/audio/bgm_farm_day.wav',
        'volume': 0.42,
      });
    } catch (_) {}
  }

  Future<void> playSfx(
    String name, {
    double volume = 0.85,
    double rate = 1.0,
  }) async {
    if (sfxMuted) return;
    try {
      await _channel.invokeMethod('playSfx', {
        'name': name,
        'volume': volume,
        'rate': rate,
      });
    } catch (_) {}
  }

  Future<void> toggleAudio() async {
    final mute = !(musicMuted && sfxMuted);
    musicMuted = mute;
    sfxMuted = mute;
    try {
      await _channel.invokeMethod('setMusicMuted', {'muted': musicMuted});
      await _channel.invokeMethod('setSfxMuted', {'muted': sfxMuted});
    } catch (_) {}
    if (!mute) {
      await startBgm();
      await playSfx('sfx_ui_click', volume: 0.75);
    }
  }

  Future<void> pauseBgm() async {
    try {
      await _channel.invokeMethod('pauseBgm');
    } catch (_) {}
  }

  Future<void> resumeBgm() async {
    try {
      await _channel.invokeMethod('resumeBgm');
    } catch (_) {}
  }
}
