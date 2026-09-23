import 'package:flutter_test/flutter_test.dart';
import 'package:jungle_runner/models/daily_challenge.dart';

void main() {
  group('DailyChallenge', () {
    test('same calendar date creates the same challenge id seed and title', () {
      final morning = DailyChallenge.forDate(DateTime(2026, 6, 28, 1, 15));
      final evening = DailyChallenge.forDate(DateTime(2026, 6, 28, 23, 45));

      expect(morning.id, '2026-06-28');
      expect(evening.id, '2026-06-28');
      expect(morning.seed, evening.seed);
      expect(morning.title, evening.title);
      expect(morning.subtitle, evening.subtitle);
    });

    test('different dates create different deterministic seeds', () {
      final today = DailyChallenge.forDate(DateTime(2026, 6, 28));
      final tomorrow = DailyChallenge.forDate(DateTime(2026, 6, 29));

      expect(today.id, '2026-06-28');
      expect(tomorrow.id, '2026-06-29');
      expect(today.seed, isNot(tomorrow.seed));
    });

    test('challenge copy is always available offline', () {
      final challenge = DailyChallenge.forDate(DateTime(2026, 6, 28));

      expect(challenge.title.trim(), isNotEmpty);
      expect(challenge.subtitle.trim(), isNotEmpty);
    });
  });
}
