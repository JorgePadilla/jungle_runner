import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../utils/constants.dart';
import 'storage_service.dart';

/// Handles Google Play Billing / StoreKit purchases.
///
/// Current launch scope: one consumable product, `coins_small_5000`, which
/// awards 5,000 coins. The service is intentionally product-id driven so future
/// coin packs, direct-sell skins, bundles, or remove-ads can be added without
/// rewriting the purchase flow.
class PurchaseService extends ChangeNotifier {
  static final PurchaseService instance = PurchaseService._internal();

  PurchaseService._internal();

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;

  final Map<String, ProductDetails> _productsById = {};
  final Set<String> _processedPurchaseIds = <String>{};

  bool _isInitialized = false;
  bool _isAvailable = false;
  bool _isLoadingProducts = false;
  bool _isPurchasing = false;
  String? _lastError;
  String? _lastMessage;
  int _lastAwardedCoins = 0;
  int _deliverySequence = 0;

  bool get isInitialized => _isInitialized;
  bool get isAvailable => _isAvailable;
  bool get isLoadingProducts => _isLoadingProducts;
  bool get isPurchasing => _isPurchasing;
  String? get lastError => _lastError;
  String? get lastMessage => _lastMessage;
  int get lastAwardedCoins => _lastAwardedCoins;
  int get deliverySequence => _deliverySequence;
  List<ProductDetails> get products => List.unmodifiable(_productsById.values);

  ProductDetails? productById(String productId) => _productsById[productId];

  ProductDetails? get smallCoinPackProduct =>
      _productsById[PurchaseConstants.smallCoinPackId];

  Future<void> init() async {
    if (_isInitialized) {
      return;
    }

    _purchaseSubscription ??= _iap.purchaseStream.listen(
      _handlePurchaseUpdates,
      onDone: () {
        _purchaseSubscription?.cancel();
        _purchaseSubscription = null;
      },
      onError: (Object error) {
        _setError('Purchase update failed. Please try again.');
        debugPrint('[PurchaseService] purchase stream error: $error');
      },
    );

    await _loadProcessedPurchaseIds();
    await refreshProducts();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> refreshProducts() async {
    _isLoadingProducts = true;
    _lastError = null;
    notifyListeners();

    try {
      _isAvailable = await _iap.isAvailable();
      if (!_isAvailable) {
        _productsById.clear();
        _setError('Store unavailable. Try again later.');
        return;
      }

      final response = await _iap.queryProductDetails(
        PurchaseConstants.productIds,
      );

      if (response.error != null) {
        _productsById.clear();
        _setError('Could not load store products. Try again later.');
        debugPrint('[PurchaseService] query error: ${response.error}');
        return;
      }

      if (response.notFoundIDs.isNotEmpty) {
        debugPrint(
          '[PurchaseService] products not found: ${response.notFoundIDs}',
        );
      }

      _productsById
        ..clear()
        ..addEntries(response.productDetails.map((p) => MapEntry(p.id, p)));

      if (_productsById.isEmpty) {
        _setError('Coin pack is not available yet.');
      }
    } catch (e) {
      _productsById.clear();
      _setError('Could not connect to the store. Try again later.');
      debugPrint('[PurchaseService] refreshProducts failed: $e');
    } finally {
      _isLoadingProducts = false;
      notifyListeners();
    }
  }

  Future<void> buySmallCoinPack() async {
    await buyConsumable(PurchaseConstants.smallCoinPackId);
  }

  Future<void> buyConsumable(String productId) async {
    if (!_isInitialized) {
      await init();
    }

    final product = _productsById[productId];
    if (!_isAvailable || product == null) {
      _setError('Coin pack is not available yet.');
      return;
    }

    try {
      _isPurchasing = true;
      _lastError = null;
      _lastMessage = null;
      notifyListeners();

      final purchaseParam = PurchaseParam(productDetails: product);
      final launched = await _iap.buyConsumable(
        purchaseParam: purchaseParam,
        autoConsume: true,
      );

      if (!launched) {
        _setError('Could not start purchase. Try again.');
        _isPurchasing = false;
        notifyListeners();
      }
    } catch (e) {
      _isPurchasing = false;
      _setError('Purchase failed. Please try again.');
      debugPrint('[PurchaseService] buyConsumable failed: $e');
    }
  }

  Future<void> _handlePurchaseUpdates(
    List<PurchaseDetails> purchaseDetailsList,
  ) async {
    for (final purchase in purchaseDetailsList) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _isPurchasing = true;
          _lastMessage = 'Purchase pending...';
          notifyListeners();
          break;
        case PurchaseStatus.error:
          _isPurchasing = false;
          _setError('Purchase failed. Please try again.');
          debugPrint('[PurchaseService] purchase error: ${purchase.error}');
          await _completeIfNeeded(purchase);
          break;
        case PurchaseStatus.canceled:
          _isPurchasing = false;
          _lastMessage = 'Purchase cancelled.';
          notifyListeners();
          await _completeIfNeeded(purchase);
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _deliverPurchase(purchase);
          await _completeIfNeeded(purchase);
          break;
      }
    }
  }

  Future<void> _deliverPurchase(PurchaseDetails purchase) async {
    final rewardCoins = PurchaseConstants.coinPackRewards[purchase.productID];
    if (rewardCoins == null) {
      debugPrint('[PurchaseService] No reward configured for ${purchase.productID}');
      return;
    }

    final purchaseKey = _purchaseKey(purchase);
    if (_processedPurchaseIds.contains(purchaseKey)) {
      debugPrint('[PurchaseService] Purchase already delivered: $purchaseKey');
      return;
    }

    final storage = await StorageService.getInstance();
    await storage.addCoins(rewardCoins);
    await _markPurchaseProcessed(purchaseKey);

    _isPurchasing = false;
    _lastAwardedCoins = rewardCoins;
    _deliverySequence++;
    _lastMessage = '+$rewardCoins coins added!';
    _lastError = null;
    notifyListeners();
  }

  Future<void> _completeIfNeeded(PurchaseDetails purchase) async {
    if (purchase.pendingCompletePurchase) {
      try {
        await _iap.completePurchase(purchase);
      } catch (e) {
        debugPrint('[PurchaseService] completePurchase failed: $e');
      }
    }
  }

  Future<void> _loadProcessedPurchaseIds() async {
    final storage = await StorageService.getInstance();
    final ids = await storage.getProcessedPurchaseIds();
    _processedPurchaseIds
      ..clear()
      ..addAll(ids);
  }

  Future<void> _markPurchaseProcessed(String purchaseKey) async {
    _processedPurchaseIds.add(purchaseKey);
    final storage = await StorageService.getInstance();
    await storage.setProcessedPurchaseIds(_processedPurchaseIds.toList());
  }

  String _purchaseKey(PurchaseDetails purchase) {
    final purchaseId = purchase.purchaseID;
    if (purchaseId != null && purchaseId.isNotEmpty) {
      return purchaseId;
    }

    final transactionDate = purchase.transactionDate ?? 'no-date';
    final verificationData = purchase.verificationData.serverVerificationData;
    return '${purchase.productID}:$transactionDate:${verificationData.hashCode}';
  }

  void _setError(String message) {
    _lastError = message;
    _lastMessage = null;
    notifyListeners();
  }
}
