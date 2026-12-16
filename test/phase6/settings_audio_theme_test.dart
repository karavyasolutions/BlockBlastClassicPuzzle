import 'package:flutter_test/flutter_test.dart';
import 'package:jewel_lines/core/audio/game_audio.dart';
import 'package:jewel_lines/core/audio/sound_backend.dart';
import 'package:jewel_lines/core/haptics/game_haptics.dart';
import 'package:jewel_lines/data/local/key_value_store.dart';
import 'package:jewel_lines/data/models/game_settings.dart';
import 'package:jewel_lines/data/repositories/settings_repository.dart';
import 'package:jewel_lines/game/controllers/drag_controller.dart';
import 'package:jewel_lines/game/logic/line_clear_service.dart';
import 'package:jewel_lines/game/logic/scoring_service.dart';
import 'package:jewel_lines/game/logic/turn_resolver.dart';
import 'package:jewel_lines/game/models/grid_point.dart';
import 'package:jewel_lines/game/models/jewel_color.dart';
import 'package:jewel_lines/game/models/piece.dart';
import 'package:jewel_lines/game/models/piece_catalogue.dart';
import 'package:jewel_lines/game/rendering/block_painting.dart';
import 'package:jewel_lines/game/rendering/block_theme.dart';

PlacementOutcome outcome({
  String shape = 'domino',
  int lines = 0,
  int streakAfter = 0,
  bool perfect = false,
}) => PlacementOutcome(
  piece: Piece(
    id: 1,
    shape: PieceCatalogue.byId(shape)!,
    color: JewelColor.ruby,
  ),
  origin: const GridPoint(0, 0),
  lines: CompletedLines(
    rows: List.generate(lines, (i) => i),
    columns: const [],
  ),
  clearedCells: const {},
  score: ScoreBreakdown(
    placementPoints: 2,
    baseLinePoints: ScoringService.baseLinePoints(lines),
    multiplier: 1,
    perfectClearBonus: perfect ? 300 : 0,
    comboAfter: ComboState(streak: streakAfter),
  ),
);

void main() {
  group('SettingsRepository', () {
    test('defaults match the plan', () {
      const d = GameSettings();
      final s = SettingsRepository(InMemoryKeyValueStore()).value;
      expect(s, d);
      expect(d.soundEffects && d.music && d.vibration, isTrue);
      expect(d.showDropPreview, isTrue);
      expect(d.colorBlindSymbols || d.reduceEffects, isFalse);
      expect(d.pieceLift, PieceLift.medium);
      expect(d.blockThemeId, 'jewel');
    });

    test('changes notify immediately and survive a restart', () async {
      final store = InMemoryKeyValueStore();
      final repo = SettingsRepository(store);
      var notified = 0;
      repo.addListener(() => notified++);
      await repo.update(
        (s) => s.copyWith(
          music: false,
          vibration: false,
          colorBlindSymbols: true,
          reduceEffects: true,
          showDropPreview: false,
          pieceLift: PieceLift.high,
          blockThemeId: 'neon',
        ),
      );
      expect(notified, 1);
      await repo.update((s) => s); // no change → no notification
      expect(notified, 1);

      final reloaded = SettingsRepository(store).value;
      expect(reloaded, repo.value);
      expect(reloaded.pieceLift, PieceLift.high);
      expect(reloaded.blockThemeId, 'neon');
      expect(reloaded.soundEffects, isTrue);
    });

    test('unknown stored values fall back to defaults', () async {
      final store = InMemoryKeyValueStore();
      await store.setString('settings.pieceLift', 'stratosphere');
      final s = SettingsRepository(store).value;
      expect(s.pieceLift, PieceLift.medium);
    });
  });

  group('BlockTheme', () {
    test('seven themes with stable ids and all seven colours', () {
      expect(BlockTheme.all.map((t) => t.id), [
        'jewel',
        'candy',
        'wood',
        'neon',
        'ocean',
        'galaxy',
        'gold',
      ]);
      // Each theme has its own drawing style.
      expect(BlockTheme.all.map((t) => t.style).toSet(), hasLength(7));
      for (final t in BlockTheme.all) {
        for (final c in JewelColor.values) {
          expect(() => t[c], returnsNormally, reason: '${t.id} $c');
        }
        // Colours within a theme are distinct so pieces stay readable.
        expect(JewelColor.values.map((c) => t[c]).toSet(), hasLength(7));
      }
    });

    test('unknown id falls back to Jewel', () {
      expect(BlockTheme.byId('lava'), BlockTheme.jewel);
      expect(BlockTheme.byId('wood'), BlockTheme.wood);
    });

    test('colour-blind symbols toggle without changing the theme', () {
      final t = BlockTheme.candy.withSymbols(true);
      expect(t.id, 'candy');
      expect(t.showSymbols, isTrue);
      expect(t.withSymbols(false), BlockTheme.candy);
      expect(t == BlockTheme.candy, isFalse);
    });

    test('each colour has its own symbol shape', () {
      final signatures = <String>{};
      for (final c in JewelColor.values) {
        final b = BlockPainting.symbolPath(
          c,
          const Offset(50, 50),
          20,
        ).getBounds();
        expect(b.isEmpty, isFalse, reason: '$c');
        final m = BlockPainting.symbolPath(
          c,
          const Offset(50, 50),
          20,
        ).computeMetrics().fold<double>(0, (a, m) => a + m.length);
        signatures.add('${b.width.round()}x${b.height.round()}:${m.round()}');
      }
      expect(signatures, hasLength(7));
    });
  });

  group('GameAudio', () {
    late InMemoryKeyValueStore store;
    late SettingsRepository settings;
    late RecordingSoundBackend backend;
    late GameAudio audio;

    setUp(() async {
      store = InMemoryKeyValueStore();
      settings = SettingsRepository(store);
      backend = RecordingSoundBackend();
      audio = GameAudio(backend: backend, settings: settings);
      await audio.init();
    });

    test('placement clack varies with piece size', () {
      audio.placed(outcome(shape: 'domino'));
      audio.placed(outcome(shape: 'square'));
      audio.placed(outcome(shape: 'big_square'));
      expect(backend.played, [
        'place_small.wav',
        'place_medium.wav',
        'place_large.wav',
      ]);
    });

    test('line clear chime rises with each combo step (capped at 8)', () {
      for (final streak in [1, 2, 5, 8, 11]) {
        audio.placed(outcome(lines: 1, streakAfter: streak));
      }
      expect(backend.played.where((f) => f.startsWith('chime')), [
        'chime_1.wav',
        'chime_2.wav',
        'chime_5.wav',
        'chime_8.wav',
        'chime_8.wav',
      ]);
    });

    test('big clear and perfect clear have special sounds', () {
      audio.placed(outcome(lines: 3, streakAfter: 1));
      expect(backend.played, contains('big_clear.wav'));
      backend.played.clear();
      audio.placed(outcome(lines: 1, streakAfter: 1, perfect: true));
      expect(backend.played, contains('perfect.wav'));
      expect(backend.played, isNot(contains('big_clear.wav')));
    });

    test('sound effects setting silences everything immediately', () async {
      await settings.update((s) => s.copyWith(soundEffects: false));
      audio
        ..pickUp()
        ..placed(outcome(lines: 2, streakAfter: 1))
        ..invalid()
        ..gameOver()
        ..tap();
      expect(backend.played, isEmpty);
    });

    test(
      'music starts, follows the setting and app visibility, ducks',
      () async {
        expect(backend.musicEvents, ['start']);
        expect(backend.musicVolume, GameAudio.musicVolume);

        audio.setDucked(true);
        expect(backend.musicVolume, GameAudio.duckedVolume);
        audio.setDucked(false);
        expect(backend.musicVolume, GameAudio.musicVolume);

        audio.setAppActive(false);
        expect(backend.musicEvents.last, 'pause');
        audio.setAppActive(true);
        expect(backend.musicEvents.last, 'start');

        await settings.update((s) => s.copyWith(music: false));
        expect(backend.musicEvents.last, 'pause');
        audio.setAppActive(true); // still off
        expect(backend.musicEvents.last, 'pause');
        await settings.update((s) => s.copyWith(music: true));
        expect(backend.musicEvents.last, 'start');
      },
    );
  });

  group('GameHaptics', () {
    test('stronger feedback for bigger moments; off when disabled', () async {
      final kinds = <HapticKind>[];
      final settings = SettingsRepository(InMemoryKeyValueStore());
      final haptics = GameHaptics(
        settings: settings,
        perform: (k) async => kinds.add(k),
      );
      haptics
        ..pickUp()
        ..placed(outcome())
        ..placed(outcome(lines: 1, streakAfter: 1))
        ..placed(outcome(lines: 3, streakAfter: 1))
        ..placed(outcome(lines: 1, streakAfter: 1, perfect: true));
      expect(kinds, [
        HapticKind.tick,
        HapticKind.light,
        HapticKind.medium,
        HapticKind.heavy,
        HapticKind.heavy,
      ]);
      await settings.update((s) => s.copyWith(vibration: false));
      haptics.pickUp();
      expect(kinds, hasLength(5));
    });
  });
}
