/// Offline deterministic daily challenge definition.
///
/// The challenge is generated entirely from the local calendar date. The app
/// does not call any server to create or fetch daily challenges.
class DailyChallenge {
  final String id;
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
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// FNV-1a 32-bit hash for deterministic seeds across Dart platforms.
  static int _stableSeed(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  static String _titleForSeed(int seed) {
    const adjectives = [
      'Vine',
      'Temple',
      'Canopy',
      'Firefly',
      'River',
      'Jungle',
      'Misty',
      'Golden',
    ];
    const nouns = [
      'Dash',
      'Gauntlet',
      'Sprint',
      'Trail',
      'Run',
      'Rush',
    ];

    final adjective = adjectives[seed % adjectives.length];
    final noun = nouns[(seed ~/ adjectives.length) % nouns.length];
    return '$adjective $noun';
  }
}
