import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays bundled audio files. Abstracted so game code never depends on a
/// specific plugin and tests can use [RecordingSoundBackend].
abstract interface class SoundBackend {
  Future<void> preload(List<String> effects);

  /// Fire-and-forget sound effect.
  void play(String file, {double volume = 1});

  Future<void> startMusic(String file, {required double volume});
  Future<void> setMusicVolume(double volume);
  Future<void> pauseMusic();
  Future<void> stopMusic();
}

/// One reusable player for a sound effect.
abstract interface class EffectVoice {
  /// Plays the sound from the start (cutting it off if still playing).
  Future<void> restart(double volume);
}

/// Creates the voice for one bundled effect [file] (e.g. `pop.wav`).
typedef EffectVoiceFactory = Future<EffectVoice> Function(String file);

/// `audioplayers` implementation. Each effect gets a small, fixed set of
/// low-latency players created once and reused in turn, so playing sounds
/// never creates new native players (a long game would otherwise leak them
/// until the app runs out of memory). Music is a looping player. Audio
/// "mixes with others", so the game never stops music from another app.
class AudioplayersSoundBackend implements SoundBackend {
  AudioplayersSoundBackend({
    EffectVoiceFactory? createVoice,
    this.voicesPerEffect = 2,
  }) : _createVoice = createVoice ?? _AudioplayersVoice.create;

  static const _dir = 'audio/';

  /// How many copies of one sound can overlap.
  final int voicesPerEffect;
  final EffectVoiceFactory _createVoice;
  final Map<String, List<EffectVoice>> _voices = {};
  final Map<String, int> _next = {};
  AudioPlayer? _music;
  String? _musicFile;

  @override
  Future<void> preload(List<String> effects) async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
    } catch (e) {
      debugPrint('Audio context unavailable: $e');
    }
    for (final file in effects) {
      try {
        _voices[file] = [
          for (var i = 0; i < voicesPerEffect; i++) await _createVoice(file),
        ];
      } catch (e) {
        // Audio is optional: a device without audio must still play.
        debugPrint('Sound effect $file unavailable: $e');
      }
    }
  }

  @override
  void play(String file, {double volume = 1}) {
    final voices = _voices[file];
    if (voices == null || voices.isEmpty) return;
    final i = _next[file] ?? 0;
    _next[file] = (i + 1) % voices.length;
    voices[i].restart(volume).catchError((Object e) {
      debugPrint('Could not play $file: $e');
    });
  }

  @override
  Future<void> startMusic(String file, {required double volume}) async {
    try {
      final player = _music ??= AudioPlayer(playerId: 'music');
      if (_musicFile != file) {
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setSource(AssetSource('$_dir$file'));
        _musicFile = file;
      }
      await player.setVolume(volume);
      await player.resume();
    } catch (e) {
      debugPrint('Music unavailable: $e');
    }
  }

  @override
  Future<void> setMusicVolume(double volume) async {
    try {
      await _music?.setVolume(volume);
    } catch (_) {}
  }

  @override
  Future<void> pauseMusic() async {
    try {
      await _music?.pause();
    } catch (_) {}
  }

  @override
  Future<void> stopMusic() async {
    try {
      await _music?.stop();
    } catch (_) {}
  }
}

/// Silent backend that records calls (tests, or devices without audio).
class RecordingSoundBackend implements SoundBackend {
  final List<String> played = [];
  final List<String> musicEvents = [];
  double? musicVolume;

  @override
  Future<void> preload(List<String> effects) async {}

  @override
  void play(String file, {double volume = 1}) => played.add(file);

  @override
  Future<void> startMusic(String file, {required double volume}) async {
    musicEvents.add('start');
    musicVolume = volume;
  }

  @override
  Future<void> setMusicVolume(double volume) async => musicVolume = volume;

  @override
  Future<void> pauseMusic() async => musicEvents.add('pause');

  @override
  Future<void> stopMusic() async => musicEvents.add('stop');
}

/// [EffectVoice] backed by one low-latency `audioplayers` player.
class _AudioplayersVoice implements EffectVoice {
  _AudioplayersVoice(this._player);

  final AudioPlayer _player;

  static Future<EffectVoice> create(String file) async {
    final player = AudioPlayer();
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(
      AssetSource('${AudioplayersSoundBackend._dir}$file'),
    );
    return _AudioplayersVoice(player);
  }

  @override
  Future<void> restart(double volume) async {
    // Low-latency players only replay after stop(); resume() alone does
    // nothing once the sound has finished.
    await _player.stop();
    await _player.setVolume(volume);
    await _player.resume();
  }
}
