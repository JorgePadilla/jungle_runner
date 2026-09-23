import 'package:flutter_test/flutter_test.dart';
import 'package:jungle_runner/utils/constants.dart';

void main() {
  group('PurchaseConstants', () {
    test('small coin pack uses the planned Play product id and reward', () {
      expect(PurchaseConstants.smallCoinPackId, 'coins_small_5000');
      expect(
        PurchaseConstants.coinPackRewards[PurchaseConstants.smallCoinPackId],
        5000,
      );
    });
  });
}
