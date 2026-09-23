/// Describes how the current game run was started.
///
/// A normal run uses non-deterministic spawning. A daily challenge run uses a
/// fixed seed so every player gets the same route for a given calendar date.
/// Daily challenge data is computed locally; no server is contacted.
enum GameRunType { normal, dailyChallenge }

class GameRunMode {
  final GameRunType type;
  final int? seed;
  final String? challengeId;
  final String? title;

  const GameRunMode.normal()
      : type = GameRunType.normal,
        seed = null,
        challengeId = null,
        title = null;

  const GameRunMode.dailyChallenge({
    required this.seed,
    required this.challengeId,
    required this.title,
  }) : type = GameRunType.dailyChallenge;

  bool get isDailyChallenge => type == GameRunType.dailyChallenge;
}
