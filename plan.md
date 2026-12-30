# Block Puzzle Game — Flutter Implementation Plan

> Name: **Plocksy Blocks** (store title: “Plocksy Blocks: Jewel Puzzle”). Google Play suspended the first release, “Block Blast Classic Puzzle”, for impersonation in December 2026. Never use that name, or “Blast” next to “Block”, in the app, store listing or graphics.
>
> Source: `Block_Blast_Game_Plan.pdf` (20-page Android game design and screen-by-screen plan).
>
> Target: Android, portrait orientation, Flutter/Dart. This document translates the supplied design into an incremental implementation roadmap. The source PDF lists Unity, Godot and native options; Flutter is the implementation choice for this project.

---

## 1. Product vision

Build a polished, cheerful, relaxing block-placement puzzle. The player places fixed-shape coloured pieces on an 8×8 board. A complete row or column disappears and awards points. The game has no timer in Classic, Adventure and Daily modes. The run ends when none of the available pieces can be placed.

### Core design principles

- Easy to understand immediately: drag, fill a line, clear it.
- Calm, but strategically challenging as free board space decreases.
- Satisfying feedback: snap placement, line flashes, particles, combo feedback and gentle haptics.
- Skill-based placement with fair piece generation.
- Offline-first gameplay and local progress.
- Smooth performance on lower-end Android devices.

### Important product/IP note

The source document warns that “Block Blast” is already a well-known app name. Treat that as a working genre description, not a final brand. Use an original app name, logo, icon, artwork, UI details and Play Store listing. Do not copy another game's branding or assets.

---

## 2. Game rules and baseline values

| Item | Specification |
|---|---|
| Board | 8 columns × 8 rows |
| Pieces in tray | 3 at a time |
| Piece size | 1–9 blocks |
| Rotation / flipping | Not allowed |
| Placement | Drag and drop onto empty cells |
| Valid drop | Piece snaps into the board |
| Invalid drop | Piece returns to its tray position; no penalty |
| Clear condition | Any completely filled row or column |
| Simultaneous clears | Clear every completed row and column from the same placement |
| Refill | Generate 3 new pieces after all 3 current pieces are used |
| Classic game over | No remaining piece can fit anywhere on the board |
| Classic timer | None |

Adventure levels may later use irregular board shapes or pre-filled cells. Keep the core board model flexible enough to support these variants without complicating the first Classic release.

### Scoring

Implement these baseline values from the design document:

- Piece placement: **1 point per block** in the placed piece.
- Line clear: **10 × number of cleared lines × number of cleared lines**.
  - 1 line = 10 points
  - 2 lines = 40 points
  - 3 lines = 90 points
  - 4 lines = 160 points
- Combo: multiplier increases on consecutive placements that clear lines; maximum **×8**.
- A placement without a clear contributes to the combo reset rule; reset after 3 non-clearing placements.
- Perfect clear: **+300 points** when the entire board becomes empty after a clear.
- Daily streak bonus: **+5 per day in the streak**, capped at **+50**.
- Coins are separate from score: playing a game never awards coins. (Changed from the original `score / 50` rule.)
  - One-time welcome gift of 100 coins on the very first launch.
  - Afterwards coins are earned only by watching a rewarded ad: 10 coins per completed ad (added with ads in Phase 8).
- Store best score separately for each mode.

**Implementation clarification:** The PDF specifies combo multipliers but does not spell out the exact order of score calculation. Use a single documented rule throughout the code: add placement points, calculate base line-clear points, apply the current combo multiplier to line-clear points, then add any perfect-clear bonus. Confirm this rule in tests and keep it easy to tune.

---

## 3. Piece catalogue and generation

Create a data-driven catalogue of the 16 base shapes:

1. Domino
2. Horizontal line of 3
3. Horizontal line of 4
4. Horizontal line of 5
5. Square
6. Big square (3×3)
7. L piece
8. T piece
9. Zigzag
10. S piece
11. Corner
12. Big corner
13. Rectangle
14. Vertical line of 3
15. Vertical domino
16. J piece

Represent each shape as a list of relative cell coordinates, for example `[(0,0), (1,0), (0,1)]`. Store a stable shape ID, display name, coordinates, block count and size group. Each generated piece has one colour/theme.

Group pieces for generation:
- Small: domino, corner, line of 3.
- Medium: line of 4, square, L, J, T, zigzag, S.
- Large: line of 5, big corner, rectangle, 3×3 square.

### Fairness and difficulty

- At the start of every turn, guarantee that at least one of the three pieces has a legal placement.
- Prefer sets where all three can be placed, if possible.
- Use a bounded retry strategy; never loop forever. If a valid set cannot be generated within the retry limit, fall back to a known-safe small piece/set.
- Below 40% board occupancy, increase the weight of large pieces.
- Above 65% occupancy, favour small pieces and pieces that can complete lines.
- After score 3,000, gradually increase awkward-shape weighting (such as zigzag, S and 3×3).
- Daily mode must use a date-based deterministic seed so all players receive the same daily sequence.

Do not generate a set that has no legal move at the beginning of a turn. Also test edge cases where one piece is usable only after another piece clears a line.

---

## 4. Game modes

### Classic
- Endless, no timer.
- Goal: achieve the highest score.
- Game ends when no current piece fits.
- Save best score per mode.

### Adventure
- Level-based progression.
- Goals may include reaching a score, clearing a target number of lines, collecting gems, or emptying the board.
- Levels may use irregular shapes or pre-filled blocks.
- Award up to 3 stars per level.
- Build a level map and keep level definitions data-driven.
- This mode can follow the first playable release.

### Daily
- One fixed puzzle per calendar day.
- Date-seeded piece sequence.
- Track completion, personal best and consecutive-day streak.
- Show a calendar/streak state.
- Prevent a device date change from accidentally granting repeated daily rewards where practical; keep the initial implementation local and document its limitations.

### Time Rush
- Start with 90 seconds.
- Each line-clear event adds 2 seconds (apply once per placement that clears one or more lines unless later tuned).
- Goal: highest score before time expires.
- Pause/resume must stop and resume the timer correctly.

---

## 5. Screens and navigation

Implement the following screens and overlays. Keep the gameplay board alive underneath pause and line-clear overlays; do not recreate the game state when navigating between overlays.

### 5.1 Splash
- Original logo and game branding.
- Deep blue/violet gradient, subtle floating blocks and a loading indicator.
- Load local settings, scores, coins, selected theme and saved session.
- Initialise ads/analytics asynchronously; they must not block the first screen.
- Display long enough for the logo animation (source suggests 1.2 seconds minimum; overall splash approximately 1.5–2.5 seconds).
- Navigate to Home.

### 5.2 Home
- Best score with crown icon.
- Coin balance.
- Logo and three decorative sample pieces.
- Primary green **PLAY** button starts Classic.
- Secondary orange **ADVENTURE** button.
- Bottom navigation/actions: Modes, Shop and Settings.
- If a saved Classic game exists, offer a clear Continue / New Game choice.
- Back button: require a deliberate double-back-to-exit interaction.

### 5.3 Mode Select
- Four cards: Classic, Adventure, Daily and Time Rush.
- Each card has a piece illustration and short explanation.
- Daily card shows whether today's puzzle has been completed and the streak.
- Show each mode's best score where appropriate.
- Adventure opens the level map.

### 5.4 How To Play
- Show on first launch, and allow reopening from Settings.
- Three simple tutorial cards:
  1. Drag a piece onto the grid.
  2. Fill a complete row or column to clear it.
  3. The game ends when no piece fits.
- Explain that pieces cannot be rotated.
- “Got it!” starts the first game.
- Use actual game visuals for the mini examples.

### 5.5 Gameplay
- Top area: Pause button, current score and best score.
- Main area: responsive 8×8 board.
- Bottom tray: three available pieces.
- Drag lift above the finger so the finger does not hide the piece.
- Optional ghost preview shows the intended placement.
- Valid preview uses translucent blocks; invalid preview uses a red treatment.
- If the move completes a line, highlight the affected line(s) and show a short “LINE READY!” cue.
- Place valid pieces, clear all completed lines, update score/combo, then check refill and game-over conditions.
- Auto-pause when the app loses focus.
- Do not allow a second drag while a placement/clear animation is in a state that would make board coordinates ambiguous.

### 5.6 Line Clear and Combo feedback
This is an in-game animation/state, not a separate route.
- Flash completed lines, then remove blocks in a wave from the centre outward (about 350 ms in the source design).
- Show floating score text and combo banner.
- Play a rising note for each combo step.
- Use a stronger effect for 3+ lines and a special effect for perfect clear.
- Return automatically to the playable state after the animation.
- Respect Reduce Effects settings.

### 5.7 Pause
- Dim/freeze the game board.
- Show score and best score.
- Actions: Resume, Restart and Home.
- Resume must restore the exact board, tray, score, combo, mode and timer state.
- Ask for confirmation before restarting a high-scoring run (source suggests score above 500).
- Save the active game automatically.
- Android Back during gameplay opens Pause.

### 5.8 Game Over
- Friendly “NO MORE SPACE!” message.
- Show final board, score, best score/new-best state and lines cleared.
- Actions: Play Again, Revive (rewarded ad) and Home.
- Play Again starts a new game immediately.
- Revive can be used once per game: after a rewarded ad succeeds, clear a 3×3 area at the most crowded location and provide three new pieces. Define a deterministic tie-break for equally crowded areas and test it.
- If the ad is unavailable or not completed, do not grant the revive.
- Save score, coins and statistics.
- Interstitial ads must be infrequent and never appear mid-game.

### 5.9 Shop
- Show coin balance.
- Tabs: Themes and Power-ups.
- Themes: Jewel (default, free), Candy 150, Wood 200, Neon 300, Ocean 400, Galaxy 500 and Gold 600 coins. Show a live preview, price and Equipped state. Settings shows locked themes with a lock and price; tapping one opens the Shop.
- Power-ups:
  - Bomb: clears a 3×3 area; price 30 coins.
  - Shuffle: generates a new set of pieces; price 30 coins.
  - Offer a free Bomb through a rewarded ad.
- Themes are cosmetic only.
- Power-ups may be used once each per game from a small gameplay control near the tray.
- Buying requires enough coins; otherwise offer an optional rewarded-ad bonus route if configured.
- Deduct coins only after a successful purchase/use flow; prevent duplicate taps from charging twice.

### 5.10 Settings
- Sound effects toggle.
- Music toggle.
- Vibration toggle.
- Colour-blind symbols toggle.
- Reduce Effects toggle.
- Show Drop Preview toggle.
- Piece Lift selector: Low / Medium / High.
- Links: How To Play, Privacy Policy, Restore Purchases (if purchases are implemented), app version.
- Save settings locally and apply changes immediately.
- Colour-blind mode must add a shape/symbol cue to blocks so colour is not the only distinction.

### 5.11 Adventure level map
The PDF mentions a dedicated level map but does not specify a complete screen layout. Create a simple level-selection screen consistent with the visual system. Show locked/unlocked levels, earned stars and the selected level's goal. Keep level content data-driven.

---

## 6. Visual design system

Follow the source PDF's jewel-block direction while creating original assets and layouts.

### Colour palette

| Name | Hex |
|---|---|
| Ruby | `#FF6B6B` |
| Amber | `#FF9F1C` |
| Topaz | `#FFD23F` |
| Emerald | `#5CCB5F` |
| Aqua | `#20C9B0` |
| Sapphire | `#3D8BFD` |
| Amethyst | `#9B6BF2` |
| Board | `#1E2650` |
| Outline Navy | `#1B2A49` |

### Style — joyful, playful and kid-friendly
The overall UI must feel **joyful, welcoming, colourful and friendly for children**, while remaining clean, modern and easy to understand. This is a visual direction for the whole app, not just the blocks.

- Use a bright, cheerful palette with soft/light backgrounds and colourful jewel blocks. Avoid making the app feel dark, gloomy, aggressive or overly flashy.
- Prefer rounded cards, soft corners, friendly shapes, playful illustrations and gentle gradients.
- Use rounded, friendly typography (the source suggests Lilita One or Fredoka for display text; Nunito-style readable supporting text).
- Make buttons inviting and easy to recognise, with clear labels, generous touch targets and subtle press animations.
- Add small playful details such as smiling/character-like block accents, floating shapes, stars, sparkles and cheerful success reactions where they fit. Keep decoration subtle enough that it never distracts from the board.
- Use encouraging, positive messages such as “Nice!”, “Great!”, “Awesome!” and “Perfect!”. Game Over should feel friendly and encouraging, never punishing.
- Keep the board and pieces highly readable. The grid must remain the visual focus during gameplay; decorative backgrounds must not reduce contrast.
- Use smooth, gentle animations and satisfying effects. Avoid excessive shaking, flashing, clutter or constant movement; respect Reduce Effects settings.
- Make the design feel suitable for kids without making it look babyish. Aim for a polished casual puzzle game that children and adults can both enjoy.
- Keep text readable and controls comfortably sized.
- Support different screen sizes and Android safe areas; avoid hard-coded screen coordinates.

### UI acceptance criteria
- Every screen (Splash, Home, Mode Select, How To Play, Gameplay, Pause, Game Over, Shop, Settings and Adventure map) follows the same joyful visual design system.
- Home screen has a clear, cheerful primary Play action and simple navigation.
- Gameplay prioritises board readability and touch interaction over decoration.
- Buttons, cards, dialogs and shop items use consistent rounded shapes, spacing, typography and visual states.
- Provide a cohesive light/bright theme; do not introduce a dark theme as the default visual direction.
- Review the finished screens together to ensure the app feels like one consistent game rather than a collection of unrelated templates.

### Asset checklist
- Launcher icon and original logo.
- Seven jewel block colours and theme variants.
- Board panel, empty slots, ghost preview, line glow and flash overlay.
- Buttons, navigation icons, crown, coin, toggles and tray.
- Particle effects, sparkles, combo banners, confetti and perfect-clear effect.
- Sound effects and optional background music.
- Play Store feature graphic (1024×500), 512×512 app icon and 4–8 portrait screenshots.

Prefer drawing blocks and the board with Flutter vector/custom painting where practical. Use raster assets only where they provide clear value. Keep assets optimised.

---

## 7. Audio, haptics and accessibility

| Event | Feedback |
|---|---|
| Pick up piece | Soft pop; tiny 10 ms haptic tick |
| Place piece | Satisfying clack; slight pitch variation by piece size |
| Invalid drop | Gentle bloop; return piece to tray |
| Line clear | Rising chime and sparkle |
| Big clear (3+ lines) | Deeper boom/cheer; 40 ms haptic |
| Perfect clear | Special short fanfare |
| Game over | Gentle descending notes, never a harsh buzzer |
| Background music | Calm lo-fi/ambient loop, approximately 80–100 BPM; duck while paused |

Accessibility requirements:
- Colour-blind symbols on blocks.
- High contrast between occupied blocks and empty cells.
- Reduce Effects disables shake, flash and heavy particles.
- Avoid flashing faster than 3 Hz.
- Adjustable piece lift above the finger.
- Large drag targets, including a margin around the piece's visible bounds.
- Centre the tray for left-handed friendliness.
- Buttons and touch targets at least 48 dp.
- No timer in Classic, Adventure or Daily.
- Cheerful feedback (“Nice!”, “Great!”, “Superb!”, “Perfect!”); avoid shaming language after Game Over.

---

## 8. Flutter technical architecture

### 8.1 Project setup

First inspect the existing Flutter repository before changing files. Preserve working project configuration and existing conventions. If this is a new project:
- Create a Flutter Android project.
- Lock the app to portrait orientation.
- Use a clear package structure and separate game logic from UI.
- Keep Android as the initial release target; do not spend time on iOS unless requested.

Do not assume package versions. Check the current Flutter/Dart SDK and select maintained, compatible dependencies only when needed. Prefer Flutter SDK capabilities for the board, gestures and animations before adding a game engine dependency.

### 8.2 Suggested folder structure

```text
lib/
  main.dart
  app/
    app.dart
    app_router.dart
    theme/
      app_theme.dart
      game_colors.dart
      typography.dart
  core/
    constants/
    utils/
    storage/
    audio/
    haptics/
    ads/
  game/
    models/
      board.dart
      cell.dart
      piece.dart
      piece_shape.dart
      game_state.dart
      game_mode.dart
      game_stats.dart
    logic/
      placement_validator.dart
      line_clear_service.dart
      scoring_service.dart
      piece_generator.dart
      game_over_checker.dart
      revive_service.dart
      adventure_level_service.dart
    controllers/
      game_controller.dart
      drag_controller.dart
    rendering/
      board_painter.dart
      piece_painter.dart
      effects_painter.dart
    widgets/
      game_board.dart
      piece_tray.dart
      draggable_piece.dart
      score_header.dart
  features/
    splash/
    home/
    mode_select/
    how_to_play/
    gameplay/
    pause/
    game_over/
    shop/
    settings/
    adventure/
  data/
    repositories/
    local/
    models/
  assets/
    images/
    audio/
```

This is a suggested starting structure, not a requirement to create every file immediately. Keep the project simpler if the existing app already has a good architecture.

### 8.3 Core models

Use typed, immutable or carefully controlled models.

- `Board`: 8×8 cells, occupancy and optional level constraints.
- `Cell`: empty/occupied state, colour/theme and optional accessibility symbol.
- `PieceShape`: stable ID and list of relative `(x, y)` coordinates.
- `Piece`: shape, colour, tray ID and used/available state.
- `GameState`: board, current three pieces, score, best score, lines cleared, combo, mode, status, timer and power-up availability.
- `GameMode`: Classic, Adventure, Daily, Time Rush.
- `GameStats`: completed games, high scores, lines, revive use and other local stats.

Do not make widgets the source of truth for game rules. The controller/domain layer owns state transitions; widgets render state and forward user actions.

### 8.4 Core services

- `PlacementValidator`: checks whether every piece cell is within bounds and currently empty.
- `LineClearService`: finds all full rows and columns after placement; clear their union in one operation so intersections are not counted twice as separate cells.
- `ScoringService`: computes placement, line, combo and perfect-clear points.
- `PieceGenerator`: seeded/weighted generation with fairness checking.
- `GameOverChecker`: tests every remaining piece at every board origin.
- `ReviveService`: selects and clears a 3×3 region and supplies new pieces after successful ad completion.
- `LocalGameRepository`: saves/restores active game and progression.
- `SettingsRepository`: persists settings.
- `AdService`: abstraction for rewarded and interstitial ads; game logic must not depend directly on a specific ad SDK.
- `AudioService` and `HapticsService`: centralise feedback and honour settings.

### 8.5 Board and placement algorithms

A piece fits at origin `(x, y)` when every relative cell `(dx, dy)` maps to an in-bounds empty board cell `(x + dx, y + dy)`.

After a valid placement:
1. Validate the move again in the controller (never trust preview alone).
2. Place all piece cells atomically.
3. Add placement points.
4. Find all full rows and columns.
5. If any are full, clear the union of their cells, calculate line score and update combo.
6. If the board is empty after clearing, award perfect-clear bonus.
7. Update line and mode objectives.
8. Mark the selected tray piece as used.
9. If all three are used, generate the next three-piece set.
10. Check whether any current piece fits. If none fits, enter Game Over.

Game-over checking should test all legal origins for all remaining pieces. Board is only 64 cells, so a straightforward exhaustive check is acceptable.

### 8.6 Drag-and-drop implementation

- Use Flutter pointer/gesture handling with a clear separation between tray coordinates and board coordinates.
- Lift the selected piece above the finger; expose Low/Medium/High lift settings.
- Convert pointer position to the board's local coordinate system.
- Snap the piece origin to the nearest candidate cell.
- Render a ghost preview on a separate visual layer.
- Show valid/invalid state and any lines that would clear.
- On release, revalidate and either commit the move or animate the piece back.
- Ensure scrolling/system gestures do not accidentally trigger a placement.
- Test on different aspect ratios and with one-handed use.

### 8.7 Rendering and animation

Use `CustomPainter` or composable widgets for the 8×8 board and pieces. Keep the board geometry responsive and calculate cell size from available constraints. Avoid rebuilding unrelated screens on every pointer movement. Keep drag preview rendering efficient.

Target 60 FPS on devices with 3 GB RAM. Keep drag latency under 30 ms as a target. Use lightweight particles and provide a reduced-effects path.

### 8.8 Persistence and lifecycle

Persist:
- Best scores per mode.
- Coins.
- Owned and equipped themes.
- Settings.
- Daily completion and streak data.
- Adventure progress and stars.
- Current active game, including board, pieces, score, combo, mode, timer and power-up state.

Save after meaningful state changes and when the app is paused/backgrounded. On resume, restore the exact state. Use a versioned save schema so future app updates can migrate stored data safely.

---

## 9. Ads, purchases and analytics

Monetization must be optional and must not interrupt active gameplay.

### Ad placements from the source design
- Rewarded ad: revive after Game Over.
- Rewarded ad: free Bomb.
- Rewarded ad: +10 coins per completed ad (the only way to earn coins after the welcome gift). The button is always visible; if no ad is ready, tapping it shows a "No ad available right now" message.
- Interstitial: on every 5th Game Over, counted across app restarts (shown ~1.2 s after the board fills, once the Game Over card is up); never mid-game. (Changed from "every Game Over".)
- Banner: at the bottom of every screen except Splash (Home, Gameplay, Shop, Settings, How to Play, Privacy Policy).
- One-time Remove Ads purchase: removes interstitial and banner, not rewarded ads.
- Theme packs and optional power-up bundles may be added later.

### Engineering rules
- Create an ad abstraction so the game remains playable if ads fail, are unavailable or the device is offline.
- Grant a reward only from the ad SDK's confirmed reward callback.
- Never grant revive, coins or power-ups merely because the ad was requested or opened.
- Prevent duplicate reward callbacks from granting duplicate rewards.
- Do not show an interstitial during a game, drag, line-clear animation or immediately after a user action where it would feel disruptive.
- Add consent/privacy handling required by the selected ad provider and applicable regions.
- Keep test ad IDs during development; use production IDs only for release builds.

### Analytics
Track only what is needed to understand game quality:
- Score distribution and game duration.
- Lines cleared per game.
- Revive impressions, acceptance and successful completion.
- Retry within 5 seconds.
- Day-1 and Day-7 retention.
- Games per session.
- Ad opt-in rate.
- Theme/power-up purchases.
- Adventure level drop-off.
- Crash-free users (source target: above 99.5%).

Do not block gameplay on analytics. Document collected data for the Play Store Data Safety declaration and privacy policy.

---

## 10. Development phases and acceptance criteria

Build in small, testable phases. Do not implement every screen and monetization feature before the core game works.

### Phase 0 — Repository inspection and foundation
Tasks:
- Inspect Flutter/Dart versions, current project structure and Android configuration.
- Identify existing dependencies and conventions.
- Create the app theme, portrait layout, navigation foundation and basic persistence abstraction.
- Add a simple debug menu or development-only state inspector if useful.

Done when:
- App builds and launches on an Android emulator/device.
- Portrait layout and safe areas work.
- No unnecessary dependencies or unrelated configuration changes are introduced.

### Phase 1 — Board and piece rendering
Tasks:
- Implement 8×8 board model and responsive board renderer.
- Implement all 16 shape definitions.
- Render three pieces in a tray.
- Draw the initial jewel palette and empty slots.

Done when:
- Board is exactly 8×8.
- Every shape renders with correct cell coordinates.
- Layout works on small and large portrait devices.

### Phase 2 — Drag, drop and preview
Tasks:
- Implement touch pickup, piece lift and pointer tracking.
- Convert pointer position to board origin.
- Add snapping and valid/invalid ghost previews.
- Commit valid placements and return invalid drops to tray.
- Prevent accidental double placement.

Done when:
- Pieces can be placed only on valid empty cells.
- Invalid drops do not alter board or score.
- Dragging remains responsive and the finger does not hide the lifted piece.

### Phase 3 — Lines, score and combos
Tasks:
- Detect full rows and columns after every placement.
- Clear simultaneous rows/columns correctly.
- Add placement points, line points, combo and perfect clear.
- Animate line clear and score feedback.
- Add unit tests for scoring and simultaneous clears.

Done when:
- All scoring examples in Section 2 pass.
- Intersections of cleared rows/columns are handled correctly.
- Board state after clear is deterministic.

### Phase 4 — Generator and complete Classic mode
Tasks:
- Implement the 16-shape generator and fairness rule.
- Implement adaptive weights and score-based difficulty ramp.
- Refill after all three pieces are used.
- Implement game-over detection.
- Store best Classic score and current game.

Done when:
- A new set always has at least one legal move.
- Game Over appears only when no remaining piece can fit.
- Classic can be played from start to finish and restored after app backgrounding/relaunch.

### Phase 5 — Main screens and navigation
Tasks:
- Build Splash, Home, Mode Select and How To Play.
- Build Gameplay, Pause and Game Over.
- Implement restart, resume, home and Android Back behaviour.
- Keep the game state intact under overlays.

Done when:
- User can navigate the complete Classic flow without losing state unexpectedly.
- Tutorial is shown once and can be reopened.
- Pause/resume and restart work reliably.

### Phase 6 — Visual polish, themes and settings
Tasks:
- Polish original jewel block visuals, typography, backgrounds and buttons.
- Add Candy, Wood and Neon themes.
- Add Settings toggles, colour-blind symbols, piece lift and reduced effects.
- Add sound and haptics.

Done when:
- Theme changes affect blocks without changing game rules.
- Settings persist across app restarts and apply immediately.
- Reduced-effects and colour-blind modes work.

### Phase 7 — Coins, Shop and power-ups
Tasks:
- 100-coin welcome gift once; no coins from score.
- Build Shop tabs and theme purchase/equip flows.
- Implement Bomb and Shuffle with once-per-game limits.
- Add coin balance and transaction safety.

Done when:
- Purchases deduct the correct amount exactly once.
- Insufficient balance is handled clearly.
- Power-ups cannot be used more than allowed.

### Phase 8 — Ads and optional purchases
> **Scope decision:** only the ads below are built (banners, Game Over interstitial, rewarded +10 coins). Rewarded revive, free Bomb via ad and Remove Ads are not planned.

Tasks:
- Integrate a current, Flutter-compatible ad provider after checking its official documentation.
- Implement rewarded revive, free Bomb and optional coin reward.
- Interstitial on every 5th Game Over; banners on every screen except Splash; rewarded "Watch ad +10 coins" on the Game Over card and in the Shop.
- Real AdMob app ID in `android/admob.properties`; real ad unit IDs in `lib/core/ads/ad_config.dart` are used in release builds only. Debug/profile builds use Google's test units.
- Add Remove Ads purchase only if desired.
- Add consent, privacy and test/production configuration.

Done when:
- Rewards are granted only after confirmed completion.
- Ad failure/cancellation never blocks gameplay.
- No ad appears mid-game.
- Test ad configuration is used during development.

### Phase 9 — Additional modes
> **Scope decision: not planned.** Adventure, Daily and Time Rush are out of scope; the app ships with Classic only. The Mode Select screen and all "Coming soon" placeholders were removed.

Tasks:
- Implement Adventure goals, level data, level map and stars.
- Implement date-seeded Daily mode and streak calendar.
- Implement Time Rush countdown and +2-second clear bonus.
- Save separate best scores and progress per mode.

Done when:
- Each mode follows its own rules and progress is persisted.
- Daily sequence is reproducible for the same date.
- Time Rush timer pauses and resumes correctly.

### Phase 10 — QA, optimisation and Play Store release
Tasks:
- Run unit, widget and integration tests.
- Test low-memory Android devices and multiple screen sizes.
- Test offline play, lifecycle interruptions and corrupted/old save data.
- Profile board rendering and drag interactions.
- Prepare signed Android App Bundle (AAB), store assets and policy declarations.
- Complete closed testing and fix issues before production rollout.

Done when:
- No known critical gameplay/data-loss bugs remain.
- Release build is signed and installs successfully.
- Store listing, privacy policy and required Play Console declarations are ready.

---

## 11. Testing plan

### Unit tests
- Every piece shape has valid, non-duplicate coordinates.
- Placement works at corners and edges.
- Out-of-bounds and occupied-cell placements fail.
- Full row, full column and simultaneous row/column clears work.
- Clearing a crossing row and column removes each cell once.
- Score formula for 1–4 lines is correct.
- Combo increments, caps at ×8 and resets according to the defined rule.
- Perfect clear bonus is awarded only when the board is empty after clear.
- Generator fairness always provides at least one legal move.
- Game-over checker examines all remaining pieces.
- Daily seed produces repeatable piece sequences.
- Revive clears the intended 3×3 region and grants a new tray.
- Coin rounding and purchases are deterministic.

### Widget/integration tests
- Home → Classic → Pause → Resume.
- Pause → Restart confirmation → new game.
- Game Over → Play Again.
- Game Over → Home.
- Shop theme preview, purchase and equip.
- Settings persist after relaunch.
- Tutorial first-launch and replay flows.
- Rewarded ad success, cancellation and failure.
- App background/resume during a game.
- Drag-and-drop on multiple device sizes.

### Performance targets from the source
- 60 FPS on devices with 3 GB RAM.
- Cold start under 3 seconds.
- APK under 25 MB as a target (verify actual Flutter release size; do not sacrifice required functionality to hit this target).
- Drag latency under 30 ms.

---

## 12. Google Play Store checklist

- Choose a unique app title, package/application ID and original branding.
- Generate a signed Android App Bundle (AAB).
- Target the Android API level currently required by Google Play at release time.
- Prepare a privacy policy URL.
- Complete Data Safety, content rating and ads declarations accurately.
- Prepare:
  - 512×512 app icon.
  - 1024×500 feature graphic.
  - 4–8 portrait screenshots showing gameplay, combos, themes and Game Over.
- Complete the closed-testing requirements applicable to the developer account; verify current Play Console rules at release time.
- Soft launch, monitor crashes/retention/ratings, then expand rollout.

---

## 13. Instructions for the AI developer

Follow these rules while implementing this plan:

1. **Inspect before editing.** Start by inspecting the existing Flutter project, SDK versions, dependencies and current files. Do not overwrite a working project.
2. **Work phase by phase.** Implement only the current phase, then run formatting, static analysis and relevant tests before moving on.
3. **Do not fake functionality.** Buttons must perform their stated actions. Do not leave placeholder screens presented as completed features.
4. **Separate rules from UI.** Core game logic must be testable without Flutter widgets.
5. **Follow the joyful UI direction.** Make every screen playful, bright, welcoming and kid-friendly while keeping the layout modern, clean and readable. Do not use a dark default theme or clutter the gameplay board.
6. **Use data-driven shapes and levels.** Avoid hard-coding shape logic into individual widgets.
7. **Preserve state.** Pause, app backgrounding and relaunch must not silently reset a game.
8. **Handle edge cases.** Test simultaneous clears, invalid drops, empty boards, no-fit detection, ad failures and repeated taps.
9. **Use compatible dependencies only.** Check official package documentation and compatibility with the installed Flutter/Dart version before adding a package.
10. **Keep ads optional and safe.** Use test IDs during development and grant rewards only after confirmed reward callbacks.
11. **Do not copy protected branding/assets.** Create an original visual identity.
12. **Report progress clearly.** At the end of each phase, list files changed, functionality completed, commands/tests run, results, known issues and the next phase.
13. **Ask before major scope changes.** Do not silently remove features or change game rules from this plan.

### First task for the AI

Begin with **Phase 0 only**:
- Inspect the current repository and Flutter environment.
- Summarise the existing project structure and any issues.
- Propose the minimal foundation changes required.
- Do not start implementing all game features in one pass.
- After Phase 0 is complete and verified, proceed to Phase 1.
