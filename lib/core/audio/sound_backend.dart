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

/// `audioplayers` implementation. Effects use low-latency pools; music is a
/// looping player. Audio "mixes with others", so the game never stops music
/// the player is listening to in another app.
class AudioplayersSoundBackend implements SoundBackend {
  static const _dir = 'audio/';

  final Map<String, AudioPool> _pools = {};
  AudioPlayer? _music;
  String? _musicFile;

  @override
  Future<void> preload(List<String> effects) async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
      for (final file in effects) {
        _pools[file] = await AudioPool.createFromAsset(
          path: '$_dir$file',
          maxPlayers: 4,
          playerMode: PlayerMode.lowLatency,
        );
      }
    } catch (e) {
      // Audio is optional: a device without audio must still play.
      debugPrint('Sound effects unavailable: $e');
    }
  }

  @override
  void play(String file, {double volume = 1}) {
    final pool = _pools[file];
    if (pool == null) return;
    pool.start(volume: volume).catchError((Object e) {
      debugPrint('Could not play $file: $e');
      return () async {};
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
