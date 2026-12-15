import '../../data/repositories/game_repository.dart';
import '../../game/controllers/game_controller.dart';

/// Persists a [GameController] after every state change:
///   * in progress → active game saved, best score updated;
///   * game over   → best score updated, active save removed so the next
///     launch starts fresh.
class GameAutosave {
  GameAutosave({required this.game, required this.repository}) {
    game.addListener(save);
  }

  final GameController game;
  final GameRepository repository;

  /// Writes the current state now (also called when the app is
  /// backgrounded). Fire-and-forget: storage errors never block gameplay.
  Future<void> save() async {
    try {
      await repository.recordScore(game.mode, game.score);
      if (game.isGameOver) {
        await repository.clearActiveGame(game.mode);
      } else {
        await repository.saveActiveGame(game.snapshot());
      }
    } catch (_) {
      // Keep playing; the next change retries the save.
    }
  }

  void dispose() => game.removeListener(save);
}
