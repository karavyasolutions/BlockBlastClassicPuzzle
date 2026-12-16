import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/core/audio/game_audio.dart';
import 'package:jewel_lines/core/audio/sound_backend.dart';

class FakeVoice implements EffectVoice {
  FakeVoice(this.file);

  final String file;
  int plays = 0;
  double? lastVolume;

  @override
  Future<void> restart(double volume) async {
    plays++;
    lastVolume = volume;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a long session never creates new players (no leak)', () async {
    final created = <FakeVoice>[];
    final backend = AudioplayersSoundBackend(
      createVoice: (file) async => FakeVoice(file)..let(created.add),
    );
    await backend.preload(GameAudio.effects);
    final afterPreload = created.length;
    expect(afterPreload, GameAudio.effects.length * 2);

    // ~1000 sounds: far more than a few minutes of play.
    for (var i = 0; i < 1000; i++) {
      backend.play(GameAudio.effects[i % GameAudio.effects.length]);
    }
    await Future<void>.delayed(Duration.zero);
    expect(created.length, afterPreload);
    expect(created.fold(0, (n, v) => n + v.plays), 1000);
  });

  test('voices of one effect take turns so sounds can overlap', () async {
    final created = <FakeVoice>[];
    final backend = AudioplayersSoundBackend(
      createVoice: (file) async => FakeVoice(file)..let(created.add),
    );
    await backend.preload(['pop.wav']);
    backend.play('pop.wav', volume: 0.7);
    backend.play('pop.wav');
    backend.play('pop.wav');
    await Future<void>.delayed(Duration.zero);
    expect(created.map((v) => v.plays), [2, 1]);
    expect(created[1].lastVolume, 1);
  });

  test('a failing or unknown sound never throws', () async {
    final backend = AudioplayersSoundBackend(
      createVoice: (file) async =>
          file == 'bad.wav' ? throw Exception('no audio') : FakeVoice(file),
    );
    await backend.preload(['bad.wav', 'pop.wav']);
    backend.play('bad.wav');
    backend.play('missing.wav');
    backend.play('pop.wav');
  });
}

extension<T> on T {
  void let(void Function(T) f) => f(this);
}
