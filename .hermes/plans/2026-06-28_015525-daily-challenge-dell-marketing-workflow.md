# Daily Challenge + Dell-as-Dev-Tool + Marketing Workflow Implementation Plan

> **For Hermes:** Use subagent-driven-development skill to implement this plan task-by-task.

**Goal:** Add a fully offline Daily Challenge retention loop to Jungle Runner, use the Dell server only as a development/build-time/business tool (never as app runtime infrastructure), then build a repeatable marketing workflow that turns each daily challenge into promo assets/posts.

**Architecture:** Daily Challenge is 100% offline using deterministic date-based seeds, local daily bests, and streak rewards. There is NO production backend and the shipped app never calls the Dell server. Dell is a workshop: it can pre-generate assets/content that get baked into the app as static files at build time, run dev tooling (balance bot, asset generation), and power Jorge's separate marketing/business workflow. The app binary never phones home.

**Tech Stack:** Flutter/Flame/Dart, SharedPreferences, existing `StorageService`, existing menu/game screens, plus (dev-side only) Dell Ubuntu server, Ollama, Hermes cron.

---

## HARD ARCHITECTURE RULE (read first)

**The Dell server is NEVER part of the shipped app and NEVER a production dependency.**

- No production user's device ever makes a network call to Dell.
- If Dell is offline, the app is completely unaffected.
- Dell may only:
  1. Pre-generate content/assets that get **compiled/bundled into the app as static files** at build time.
  2. Run **dev tooling** (e.g. self-playing balance bot, asset generation) that never ships.
  3. Power Jorge's **separate marketing/business workflow** (post drafts), which users never touch.
- If a real global leaderboard is ever wanted, use a managed service (Firebase/Supabase) — NOT Dell. That is out of scope here.

---

## Current Context / Facts

- Project: `/Users/jorgepadilla/jungle_runner/`
- Package: `com.taphn.jungle_runner`
- Flutter binary: `/Users/jorgepadilla/Downloads/flutter/bin/flutter`
- Existing app structure:
  - Main menu: `lib/screens/main_menu_screen.dart`
  - Game wrapper: `lib/screens/game_screen.dart`
  - Flame game: `lib/game/jungle_runner_game.dart`
  - Difficulty: `lib/game/managers/difficulty_manager.dart`
  - Obstacle/coin/power-up spawning: `lib/game/managers/obstacle_manager.dart`
  - Obstacle factory: `lib/game/components/obstacle.dart`
  - Local persistence: `lib/services/storage_service.dart`
  - Constants: `lib/utils/constants.dart`, `lib/game/config/game_config.dart`
  - Existing daily reward dialog (separate feature): `lib/widgets/daily_reward_dialog.dart`
  - Existing missions and dashboard
  - In-progress IAP coin pack
- Current working tree is dirty from QA/IAP/first-minute tuning. Do NOT commit/push without Jorge's permission.

---

## Product Goal

Daily Challenge should:

1. **Retention:** Give players a reason to return daily.
2. **Fairness:** Same seeded route for everyone on the same date (purely client-side via date math — no server needed for this).
3. **Marketing hook:** Give Jorge a new daily content unit to promote.

Daily Challenge must not block normal Play and must work fully offline.

---

# Phase 0 — Safety / Release Hygiene

### Task 0.1: Decide release baseline before feature work

**Objective:** Don't mix unfinished Daily Challenge code into the production AAB.

**Steps:**
1. Confirm whether production versionCode 6 should include the already-implemented first-minute tuning.
2. If yes, rebuild/verify the production AAB before starting Daily Challenge code.
3. Build Daily Challenge on the current tree but keep changes clearly scoped (Jorge prefers speed over branching overhead).

**Risk:** Working tree already has IAP, QA fixes, first-minute tuning, and generated screenshots. Do not blindly `git add .`.

---

# Phase 1 — Offline Daily Challenge (the only thing that ships)

## User-facing behavior

- Main menu shows a compact **DAILY CHALLENGE** card/button near Play.
- Tapping it starts today's seeded challenge.
- Today's challenge uses a deterministic obstacle/coin/power-up sequence derived from the date — identical for everyone, computed locally.
- Game Over for a daily run records locally:
  - daily best score for that date
  - attempts count
  - last played day + streak increment
- Works completely offline. No backend. No Dell call.

---

### Task 1.1: Add Daily Challenge model

**Files:**
- Create: `lib/models/daily_challenge.dart`
- Test: `test/daily_challenge_test.dart`

**Implementation sketch:**

```dart
class DailyChallenge {
  final String id; // e.g. 2026-06-28
  final int seed;
  final String title;
  final String subtitle;
  final DateTime date;

  const DailyChallenge({
    required this.id,
    required this.seed,
    required this.title,
    required this.subtitle,
    required this.date,
  });

  static DailyChallenge forDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final id = _formatDate(normalized);
    final seed = _stableSeed(id);
    return DailyChallenge(
      id: id,
      seed: seed,
      title: _titleForSeed(seed),
      subtitle: 'Same route for everyone today',
      date: normalized,
    );
  }

  static String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // FNV-1a 32-bit, deterministic across Dart platforms.
  static int _stableSeed(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  // Offline, deterministic theme name from a small bundled word list.
  // (Optionally Dell can PRE-GENERATE a bigger list baked into the app later.)
  static String _titleForSeed(int seed) {
    const adjectives = ['Vine', 'Temple', 'Canopy', 'Firefly', 'River', 'Jungle', 'Misty', 'Golden'];
    const nouns = ['Dash', 'Gauntlet', 'Sprint', 'Trail', 'Run', 'Rush'];
    final a = adjectives[seed % adjectives.length];
    final n = nouns[(seed ~/ adjectives.length) % nouns.length];
    return '$a $n';
  }
}
```

**Tests:**

```dart
void main() {
  test('same date creates same id and seed', () {
    final a = DailyChallenge.forDate(DateTime(2026, 6, 28, 1));
    final b = DailyChallenge.forDate(DateTime(2026, 6, 28, 23));
    expect(a.id, '2026-06-28');
    expect(a.seed, b.seed);
    expect(a.title, b.title);
  });

  test('different dates create different seeds', () {
    final a = DailyChallenge.forDate(DateTime(2026, 6, 28));
    final b = DailyChallenge.forDate(DateTime(2026, 6, 29));
    expect(a.seed, isNot(b.seed));
  });
}
```

**Command:**

```bash
/Users/jorgepadilla/Downloads/flutter/bin/flutter test test/daily_challenge_test.dart
```

---

### Task 1.2: Add game run mode plumbing

**Files:**
- Create: `lib/models/game_run_mode.dart`
- Modify: `lib/screens/game_screen.dart`
- Modify: `lib/game/jungle_runner_game.dart`

**Sketch:**

```dart
enum GameRunType { normal, dailyChallenge }

class GameRunMode {
  final GameRunType type;
  final int? seed;
  final String? challengeId;
  final String? title;

  const GameRunMode.normal()
      : type = GameRunType.normal, seed = null, challengeId = null, title = null;

  const GameRunMode.dailyChallenge({
    required this.seed,
    required this.challengeId,
    required this.title,
  }) : type = GameRunType.dailyChallenge;

  bool get isDailyChallenge => type == GameRunType.dailyChallenge;
}
```

`GameScreen`:

```dart
class GameScreen extends StatefulWidget {
  final GameRunMode runMode;
  const GameScreen({super.key, this.runMode = const GameRunMode.normal()});
}
```

`JungleRunnerGame`:

```dart
final GameRunMode runMode;
JungleRunnerGame({this.runMode = const GameRunMode.normal()});
```

**Verify:**

```bash
/Users/jorgepadilla/Downloads/flutter/bin/flutter analyze lib/models/game_run_mode.dart lib/screens/game_screen.dart lib/game/jungle_runner_game.dart
```

---

### Task 1.3: Make obstacle/coin/power-up RNG seedable

**Files:**
- Modify: `lib/game/managers/obstacle_manager.dart`
- Modify: `lib/game/components/obstacle.dart`
- Optional test: `test/daily_challenge_seed_test.dart`

**Current facts:**
- `ObstacleManager` uses `final Random _random = Random();`
- `ObstacleFactory` uses a static `math.Random _random`. That static RNG must be replaced with an injected `Random` for determinism.

**Sketch:**

```dart
class ObstacleManager extends Component {
  final Random _random;
  ObstacleManager({int? seed}) : _random = seed == null ? Random() : Random(seed);
```

Replace type selection with injected RNG:

```dart
final obstacleType = jumpOnly
    ? ObstacleFactory.getRandomJumpObstacleType(_random)
    : ObstacleFactory.getRandomObstacleType(_random);
```

Factory:

```dart
static ObstacleType getRandomObstacleType(math.Random random) =>
    _weightedPool[random.nextInt(_weightedPool.length)];

static ObstacleType getRandomJumpObstacleType(math.Random random) =>
    _jumpOnlyPool[random.nextInt(_jumpOnlyPool.length)];
```

`JungleRunnerGame._initializeGame()`:

```dart
_obstacleManager = ObstacleManager(seed: runMode.seed);
```

Audit other RNG sources used during a run (power-up spawn chance, coin pattern) and route them through the same seeded `_random` so daily runs are reproducible.

**Verify:**

```bash
/Users/jorgepadilla/Downloads/flutter/bin/flutter analyze lib/game/managers/obstacle_manager.dart lib/game/components/obstacle.dart lib/game/jungle_runner_game.dart
```

---

### Task 1.4: Add Daily Challenge local storage

**Files:**
- Modify: `lib/services/storage_service.dart`
- Modify: `lib/utils/constants.dart`

**Keys (in `StorageKeys`):**

```dart
static const String dailyChallengeBestPrefix = 'daily_challenge_best_';
static const String dailyChallengeAttemptsPrefix = 'daily_challenge_attempts_';
static const String dailyChallengeLastPlayed = 'daily_challenge_last_played';
static const String dailyChallengeStreak = 'daily_challenge_streak';
```

**Methods on `StorageService`:**

```dart
Future<int> getDailyChallengeBest(String challengeId) async =>
    _prefs?.getInt('${StorageKeys.dailyChallengeBestPrefix}$challengeId') ?? 0;

Future<void> setDailyChallengeBest(String challengeId, int score) async =>
    _prefs?.setInt('${StorageKeys.dailyChallengeBestPrefix}$challengeId', score);

Future<int> getDailyChallengeAttempts(String challengeId) async =>
    _prefs?.getInt('${StorageKeys.dailyChallengeAttemptsPrefix}$challengeId') ?? 0;

Future<void> incrementDailyChallengeAttempts(String challengeId) async {
  final current = await getDailyChallengeAttempts(challengeId);
  await _prefs?.setInt('${StorageKeys.dailyChallengeAttemptsPrefix}$challengeId', current + 1);
}

Future<int> getDailyChallengeStreak() async =>
    _prefs?.getInt(StorageKeys.dailyChallengeStreak) ?? 0;

Future<void> recordDailyChallengeCompleted(String challengeId, int score, String yesterdayId) async {
  final currentBest = await getDailyChallengeBest(challengeId);
  if (score > currentBest) await setDailyChallengeBest(challengeId, score);
  await incrementDailyChallengeAttempts(challengeId);

  final lastPlayed = _prefs?.getString(StorageKeys.dailyChallengeLastPlayed);
  if (lastPlayed != challengeId) {
    final oldStreak = await getDailyChallengeStreak();
    final newStreak = lastPlayed == yesterdayId ? oldStreak + 1 : 1;
    await _prefs?.setInt(StorageKeys.dailyChallengeStreak, newStreak);
    await _prefs?.setString(StorageKeys.dailyChallengeLastPlayed, challengeId);
  }
}
```

**Note:** pass `yesterdayId` in from the caller (computed via `DailyChallenge.forDate`) to keep `storage_service.dart` free of a model import / circular dependency.

**Verify:** analyze both files; validate on emulator.

---

### Task 1.5: Record daily challenge result on Game Over

**Files:**
- Modify: `lib/game/jungle_runner_game.dart`

**Location:** after `_saveGameData(...)` inside `_gameOver()`.

**Sketch:**

```dart
if (runMode.isDailyChallenge && runMode.challengeId != null) {
  final storageService = await StorageService.getInstance();
  final yesterdayId = DailyChallenge.forDate(
    DateTime.now().subtract(const Duration(days: 1)),
  ).id;
  await storageService.recordDailyChallengeCompleted(
    runMode.challengeId!, finalScore, yesterdayId,
  );
}
```

**Decision:** daily challenge scores also count toward normal total stats/high score (keeps it simple and rewarding).

---

### Task 1.6: Add Daily Challenge card/button to main menu

**Files:**
- Modify: `lib/screens/main_menu_screen.dart`
- Optional: `lib/widgets/daily_challenge_card.dart`

**UI:** compact card near Play (menu is already crowded — keep it small):

```text
DAILY CHALLENGE — "Vine Gauntlet"
Best: 0m • Streak: 0
[PLAY TODAY]
```

**Nav:**

```dart
void _navigateToDailyChallenge() {
  final challenge = DailyChallenge.forDate(DateTime.now());
  Navigator.of(context).push(
    SlideLeftTransition(
      page: GameScreen(
        runMode: GameRunMode.dailyChallenge(
          seed: challenge.seed,
          challengeId: challenge.id,
          title: challenge.title,
        ),
      ),
    ),
  ).then((_) {
    AudioManager.instance.startMenuMusic();
    _loadGameData().then((_) { if (mounted) setState(() {}); });
  });
}
```

**State fields + `_loadGameData()` additions:**

```dart
DailyChallenge? _todayChallenge;
int _dailyChallengeBest = 0;
int _dailyChallengeStreak = 0;
// ...
_todayChallenge = DailyChallenge.forDate(DateTime.now());
_dailyChallengeBest = await _storageService.getDailyChallengeBest(_todayChallenge!.id);
_dailyChallengeStreak = await _storageService.getDailyChallengeStreak();
```

**Verify:** menu still fits above the banner ad on Pixel 9 Pro API 37; Daily Reward + Play remain visible.

---

### Task 1.7: Add Daily Challenge game HUD badge

**Files:**
- Modify: `lib/screens/game_screen.dart`

Show a small `DAILY` badge in `_buildHUD()` only when `widget.runMode.isDailyChallenge`, positioned to avoid score/pause overlap.

---

### Task 1.8: Add Game Over daily result copy

**Files:**
- Modify: `lib/screens/game_over_overlay.dart`
- Modify: `lib/screens/game_screen.dart` (pass run mode + daily best if needed)

Daily Game Over shows: today's best + "Try again to beat today's route". Normal Game Over unchanged.

---

### Task 1.9: Emulator validation for Phase 1

```bash
cd /Users/jorgepadilla/jungle_runner
/Users/jorgepadilla/Downloads/flutter/bin/flutter analyze
/Users/jorgepadilla/Downloads/flutter/bin/flutter test
/Users/jorgepadilla/Downloads/flutter/bin/flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell monkey -p com.taphn.jungle_runner -c android.intent.category.LAUNCHER 1
```

**Checks:**
1. Menu shows Daily Challenge card.
2. Tap → daily run with DAILY badge.
3. Die → daily-specific Game Over.
4. Return → daily best/streak update.
5. Replay same day → same opening sequence (visual check).
6. Normal Play still works.
7. Banner ad doesn't cover Daily Challenge/Daily Reward.

**Evidence:** `qa-report/after-fixes/daily-01-menu.png`, `daily-02-run.png`, `daily-03-result.png`, `daily-04-menu-after.png`.

---

# Phase 2 — Dell as a DEV/BUILD-TIME tool (optional, never ships)

> Everything here produces artifacts that are either baked into the app as static files or used purely for development. The app never calls Dell at runtime.

### Task 2.1 (optional): Pre-generate a year of challenge theme names on Dell

**Objective:** Richer challenge names than the small bundled list, generated once and **bundled as a static asset**.

**Dell side:**
- Use Ollama (`dolphin-llama3` / `qwen2.5:3b`) to generate ~365 kid-safe `{date_offset, title, subtitle}` entries.
- Constraints: 2–4 word title, no copyrighted terms, no money/reward claims, subtitle < 70 chars, strict JSON.

**App side:**
- Save output as `assets/data/daily_challenge_titles.json` bundled in the app.
- `DailyChallenge.forDate` reads the bundled JSON; if missing, falls back to the offline `_titleForSeed` word-list.
- **No network at runtime.** Dell only produced the file during development.

### Task 2.2 (optional): Self-playing balance bot on Dell

**Objective:** Dev tooling that runs the emulator/automated taps to measure deaths-per-stage and suggest config tuning. Outputs a report; never ships.

### Task 2.3 (optional): Asset generation on Dell

**Objective:** Generate skin/obstacle/promo art concepts (ComfyUI/Ollama). Outputs are hand-reviewed and baked into `assets/` as static PNGs. Never a runtime call.

---

# Phase 3 — Marketing Workflow (Jorge's business ops, separate from app)

> This is Jorge's promotion pipeline. Users never touch it. It can live on Dell + Hermes cron freely because it's not app infrastructure.

### Task 3.1: Generate daily marketing copy

**Objective:** Turn today's challenge into marketing-ready text via Ollama on Dell (or local).

**Output:**

```json
{
  "challenge_id": "2026-06-28",
  "title": "Vine Gauntlet",
  "short_post": "Today's Jungle Runner challenge is live: Vine Gauntlet. How far can you run?",
  "store_blurb": "Play today's seeded run and beat your best distance.",
  "hashtags": ["JungleRunner", "MobileGames", "AndroidGames"]
}
```

**Style constraints (Jorge's preference):** concrete/factual, no fake metrics, no "#1 game", no gambling/earning claims.

### Task 3.2: Deterministic promo image generator

**Files:**
- Create: `tools/render_daily_promo.py` (local) and/or on Dell.

**Output:** 1080×1080 PNG with Jungle Runner title, today's challenge name, "Play today's seeded run", Play Store URL. No fake leaderboards.

### Task 3.3: Hermes cron draft workflow

- Every morning (America/New_York): generate copy + render promo image, deliver an **approval-ready draft** to Jorge.
- Cron cannot ask questions mid-run; it delivers a draft and waits for manual approval.

### Task 3.4: Optional future auto-posting

- Only after several approved drafts and explicit Jorge approval.
- Requires `xurl` configured/authenticated.
- **Hard rule:** no auto-posting, spending, or auth actions without Jorge's explicit permission.

---

# Risks / Tradeoffs

1. **No backend = no live global leaderboard.** Accepted. Date-seeded fairness covers the core competitive feel. If a real leaderboard is ever wanted, use Firebase/Supabase, not Dell.
2. **Menu crowding.** Daily Challenge UI must be compact.
3. **VersionCode churn.** Every uploaded AAB consumes a versionCode; verify locally before upload.
4. **Marketing claims.** Keep factual.
5. **Dell artifacts must be reviewed** before baking into the app (don't ship unreviewed AI output).

---

# Recommended Execution Order

1. Build **Phase 1** offline Daily Challenge (the only shipping part).
2. Emulator QA; decide whether to include it in the next production build.
3. Optionally use **Phase 2** Dell dev tooling to enrich content/assets (baked in, never called).
4. Build **Phase 3** marketing workflow once the feature is live.

**Next action:** Build Phase 1.

---

# Build Handoff

Skills: `subagent-driven-development`, `test-driven-development`, `mobile-game-qa`, plus `cron-watchdog` for the later marketing cron.

Do not commit/push/merge or upload to Play Console without Jorge's permission.

---

# Acceptance Criteria

Phase 1 done when:
- Daily Challenge card visible on menu.
- Tapping launches a seeded daily run; normal Play still launches a normal run.
- Game Over records daily best/attempt/streak locally.
- Reopening menu shows updated daily stats.
- Tests pass; debug APK runs on emulator with screenshots.
- **The app makes zero network calls to Dell at any point.**

Phase 3 done when:
- A daily marketing draft is generated from the current challenge and delivered privately to Jorge.
- No automatic public posting without explicit permission.
