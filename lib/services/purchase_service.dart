import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../core/game_constants.dart';
import 'storage_service.dart';

/// Handles In-App Purchases (Remove Ads) across Google Play and App Store.
class PurchaseService extends ChangeNotifier {
  PurchaseService(this._storage);

  final StorageService _storage;
  final InAppPurchase _iap = InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  ProductDetails? _removeAdsProduct;
  bool _storeAvailable = false;
  bool _isBusy = false;

  bool get isStoreAvailable => _storeAvailable;
  bool get isBusy => _isBusy;
  String get removeAdsPrice => _removeAdsProduct?.price ?? r'$1.99';

  bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async {
    if (!isSupportedPlatform) return;
    try {
      _storeAvailable = await _iap.isAvailable();
      if (!_storeAvailable) return;

      _subscription = _iap.purchaseStream.listen(
        _onPurchaseUpdates,
        onError: (Object error) => debugPrint('IAP stream error: $error'),
      );

      final response = await _iap.queryProductDetails({
        GameConstants.removeAdsProductId,
      });
      if (response.productDetails.isNotEmpty) {
        _removeAdsProduct = response.productDetails.first;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('PurchaseService init skipped: $e');
    }
  }

  Future<bool> buyRemoveAds() async {
    if (!_storeAvailable || _removeAdsProduct == null) {
      return false;
    }
    _isBusy = true;
    notifyListeners();
    try {
      final param = PurchaseParam(productDetails: _removeAdsProduct!);
      return await _iap.buyNonConsumable(purchaseParam: param);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> restorePurchases() async {
    if (!_storeAvailable) return;
    _isBusy = true;
    notifyListeners();
    try {
      await _iap.restorePurchases();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.productID == GameConstants.removeAdsProductId) {
        if (purchase.status == PurchaseStatus.purchased ||
            purchase.status == PurchaseStatus.restored) {
          await _storage.setAdsRemoved(true);
        }
      }
      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
