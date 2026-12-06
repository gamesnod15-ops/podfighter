import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:pod_fighter/services/cloud_save_service.dart';

/// Returns true if the current platform supports in-app purchases.
bool get _iapSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// Handles Google Play in-app purchases.
class IAPService {
  static const Set<String> _kProductIds = {
    'coins_1000',
    'coins_5000',
    'coins_10000',
    'coins_100000',
    'coins_1000000',
    'chest_premium',
  };

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  List<ProductDetails> _products = [];
  List<String> notFoundIds = [];
  String? lastQueryError;

  void Function(PurchaseDetails)? onPurchaseSuccess;
  void Function(String)? onPurchaseError;
  void Function()? onPurchasePending;

  Future<void> initialize() async {
    if (!_iapSupported) {
      lastQueryError = 'In-app purchases are not supported on this platform.';
      return;
    }
    final available = await _iap.isAvailable();
    if (!available) {
      lastQueryError = 'Google Play Store is not available on this device.';
      return;
    }

    _subscription = _iap.purchaseStream.listen(
      _onPurchaseUpdate,
      onDone: () => _subscription?.cancel(),
      onError: (Object e) => onPurchaseError?.call(e.toString()),
    );

    await _queryProducts();
  }

  Future<void> _queryProducts() async {
    if (!_iapSupported) return;
    final response = await _iap.queryProductDetails(_kProductIds);
    _products = response.productDetails;
    notFoundIds = response.notFoundIDs;
    lastQueryError = response.error?.message;
  }

  ProductDetails? getProduct(String productId) {
    try {
      return _products.firstWhere((p) => p.id == productId);
    } catch (_) {
      return null;
    }
  }

  Future<bool> buy(String productId) async {
    if (!_iapSupported) return false;
    // Re-query if product not yet loaded
    if (getProduct(productId) == null) {
      await _queryProducts();
    }
    final product = getProduct(productId);
    if (product == null) return false;
    return _iap.buyConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          onPurchasePending?.call();
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          onPurchaseSuccess?.call(purchase);
          await _iap.completePurchase(purchase);
          // Satın alınan altın bulut kaydına da yazılsın.
          CloudSaveService.instance.saveSoon();
          break;
        case PurchaseStatus.error:
          onPurchaseError?.call(purchase.error?.message ?? 'Purchase failed');
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          break;
        case PurchaseStatus.canceled:
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          break;
      }
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}
