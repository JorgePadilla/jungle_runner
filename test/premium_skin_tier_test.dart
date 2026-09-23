import 'package:flutter_test/flutter_test.dart';
import 'package:jungle_runner/game/config/game_config.dart';

void main() {
  group('premium skin tier', () {
    test('adds four aspirational premium skins with valid base art', () {
      const expectedPremiumSkins = ['jade', 'lava', 'cyber', 'king'];

      expect(GameConfig.premiumSkinIds, expectedPremiumSkins);

      for (final skinId in expectedPremiumSkins) {
        expect(GameConfig.skinPrices[skinId], isNotNull);
        expect(GameConfig.skinPrices[skinId], greaterThanOrEqualTo(15000));
        expect(GameConfig.skinNames[skinId], isNotNull);

        final baseSkinId = GameConfig.baseSkinFor(skinId);
        expect(baseSkinId, isNot(skinId));
        expect(GameConfig.skinPrices, contains(baseSkinId));
      }
    });
  });
}
