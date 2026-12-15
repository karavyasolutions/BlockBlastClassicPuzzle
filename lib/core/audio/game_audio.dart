import '../../data/repositories/settings_repository.dart';
import '../../game/logic/turn_resolver.dart';
import 'sound_backend.dart';

/// Game sound design (see plan §7). Honours the Sound and Music settings
/// immediately.
class GameAudio {
  GameAudio({required this.backend, required this.settings}) {
    settings.addListener(_applyMusic);
  }

  final SoundBackend backend;
  final SettingsRepository settings;

  static const musicFile = 'music_loop.wav';
  static const musicVolume = 0.45;
  static const duckedVolume = 0.12;

  static const effects = [
    'pop.wav',
    'place_small.wav',
    'place_medium.wav',
    'place_large.wav',
    'invalid.wav',
    'chime_1.wav',
    'chime_2.wav',
    'chime_3.wav',
    'chime_4.wav',
    'chime_5.wav',
    'chime_6.wav',
    'chime_7.wav',
    'chime_8.wav',
    'big_clear.wav',
    'perfect.wav',
    'game_over.wav',
    'tap.wav',
  ];

  bool _appActive = true;
  bool _ducked = false;
  bool _musicRunning = false;

  Future<void> init() async {
    await backend.preload(effects);
    _applyMusic();
  }

  bool get _sfx => settings.value.soundEffects;

  void pickUp() {
    if (_sfx) backend.play('pop.wav', volume: 0.7);
  }

  /// Clack for the placement, then line-clear sounds if any.
  void placed(PlacementOutcome outcome) {
    if (!_sfx) return;
    final blocks = outcome.piece.shape.blockCount;
    backend.play(
      blocks <= 3
          ? 'place_small.wav'
          : blocks <= 5
          ? 'place_medium.wav'
          : 'place_large.wav',
    );
    if (!outcome.clearedAny) return;
    if (outcome.isPerfectClear) {
      backend.play('perfect.wav');
    } else if (outcome.lines.count >= 3) {
      backend.play('big_clear.wav');
    }
    // Rising note for each combo step.
    final step = outcome.score.comboAfter.streak.clamp(1, 8);
    backend.play('chime_$step.wav', volume: 0.8);
  }

  void invalid() {
    if (_sfx) backend.play('invalid.wav', volume: 0.6);
  }

  void gameOver() {
    if (_sfx) backend.play('game_over.wav', volume: 0.8);
  }

  /// Bomb blast.
  void bomb() {
    if (_sfx) backend.play('big_clear.wav');
  }

  /// Shuffle swish.
  void shuffle() {
    if (_sfx) backend.play('chime_3.wav', volume: 0.8);
  }

  /// Happy jingle after buying something in the Shop.
  void purchase() {
    if (_sfx) backend.play('perfect.wav', volume: 0.7);
  }

  void tap() {
    if (_sfx) backend.play('tap.wav', volume: 0.5);
  }

  /// App backgrounded/foregrounded: music stops while not visible.
  void setAppActive(bool active) {
    _appActive = active;
    _applyMusic();
  }

  /// Quieter music while paused.
  void setDucked(bool ducked) {
    _ducked = ducked;
    _applyMusic();
  }

  void _applyMusic() {
    final shouldPlay = settings.value.music && _appActive;
    final volume = _ducked ? duckedVolume : musicVolume;
    if (shouldPlay) {
      if (_musicRunning) {
        backend.setMusicVolume(volume);
      } else {
        _musicRunning = true;
        backend.startMusic(musicFile, volume: volume);
      }
    } else if (_musicRunning) {
      _musicRunning = false;
      backend.pauseMusic();
    }
  }

  void dispose() => settings.removeListener(_applyMusic);
}
