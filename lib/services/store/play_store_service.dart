import 'dart:async';
import 'dart:io';

import 'package:in_app_purchase/in_app_purchase.dart';

import 'store_service.dart';

/// Android/iOS: the platform store. Other io platforms: none.
StoreService createPlatformStore() => Platform.isAndroid || Platform.isIOS
    ? PlayStoreService()
    : const NoStoreService();

/// Google Play Billing (App Store on iOS) through `in_app_purchase`.
///
/// Purchases are checked on the device only (no server); enough for
/// cosmetic and comfort unlocks of a single-player game.
class PlayStoreService implements StoreService {
  final _iap = InAppPurchase.instance;
  final _events = StreamController<StoreEvent>.broadcast();
  final _details = <String, ProductDetails>{};
  StreamSubscription<List<PurchaseDetails>>? _sub;

  void _listen() {
    _sub ??= _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      final kind = switch (p.status) {
        PurchaseStatus.purchased ||
        PurchaseStatus.restored => StoreEventKind.owned,
        PurchaseStatus.pending => StoreEventKind.pending,
        PurchaseStatus.canceled => StoreEventKind.canceled,
        PurchaseStatus.error => StoreEventKind.failed,
      };
      _events.add(StoreEvent(kind, p.productID));
      if (p.pendingCompletePurchase) {
        // Acknowledges the purchase (Play refunds it after 3 days if not).
        try {
          await _iap.completePurchase(p);
        } catch (_) {}
      }
    }
  }

  @override
  Stream<StoreEvent> get events {
    _listen();
    return _events.stream;
  }

  @override
  Future<bool> isAvailable() async {
    _listen();
    try {
      return await _iap.isAvailable();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, String>> prices(Set<String> ids) async {
    final res = await _iap.queryProductDetails(ids);
    for (final d in res.productDetails) {
      _details[d.id] = d;
    }
    return {for (final d in res.productDetails) d.id: d.price};
  }

  @override
  Future<bool> buy(String productId) async {
    _listen();
    try {
      if (!_details.containsKey(productId)) await prices({productId});
      final d = _details[productId];
      if (d == null) return false;
      return await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: d),
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> restore() async {
    _listen();
    try {
      await _iap.restorePurchases();
    } catch (_) {}
  }
}
