import 'dart:async';
import 'dart:io';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/utils/log_service.dart';
import '../core/services/analytics_service.dart';

class PurchaseService {
  static final PurchaseService _instance = PurchaseService._internal();
  factory PurchaseService() => _instance;
  PurchaseService._internal();

  final InAppPurchase _iap = InAppPurchase.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  static const Set<String> _kProductIds = {
    'dengim_gold',
    'dengim_gold_6ay',
    'dengim_platinum_3ay',
    'dengim_platinum_6ay',
  };

  List<ProductDetails> products = [];
  bool isAvailable = false;

  Future<void> init() async {
    isAvailable = await _iap.isAvailable();
    if (!isAvailable) {
      LogService.e("In-App Purchase is not available on this device");
      return;
    }

    final Stream<List<PurchaseDetails>> purchaseUpdated = _iap.purchaseStream;
    _subscription?.cancel();
    _subscription = purchaseUpdated.listen(
      _listenToPurchaseUpdated,
      onDone: () => _subscription?.cancel(),
      onError: (error) => LogService.e("Purchase Stream Error: $error"),
    );

    await loadProducts();
  }

  Future<void> loadProducts() async {
    try {
      final ProductDetailsResponse response = await _iap
          .queryProductDetails(_kProductIds)
          .timeout(
            const Duration(seconds: 8),
            onTimeout: () {
              LogService.w("Query Product Details timed out");
              return ProductDetailsResponse(productDetails: [], notFoundIDs: _kProductIds.toList());
            },
          );

      if (response.notFoundIDs.isNotEmpty) {
        LogService.w("Products not found: ${response.notFoundIDs}");
      }
      products = response.productDetails;
      products.sort((a, b) => a.id.compareTo(b.id));
    } catch (e) {
      LogService.e("Error loading products", e);
      products = [];
    }
  }

  Future<void> buyProduct(ProductDetails product) async {
    final PurchaseParam purchaseParam = PurchaseParam(productDetails: product);
    // Tüm mağaza ürünlerimiz abonelik / non-consumable entitlement niteliğindedir
    await _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> restorePurchases() async {
    await _iap.restorePurchases();
  }

  Future<void> _listenToPurchaseUpdated(List<PurchaseDetails> purchaseDetailsList) async {
    for (var purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        continue;
      }

      if (purchaseDetails.status == PurchaseStatus.error) {
        LogService.e("Purchase Error: ${purchaseDetails.error}");
        if (purchaseDetails.pendingCompletePurchase) {
          await _iap.completePurchase(purchaseDetails);
        }
        continue;
      }

      if (purchaseDetails.status == PurchaseStatus.purchased ||
          purchaseDetails.status == PurchaseStatus.restored) {
        final delivered = await _verifyAndDeliverProduct(purchaseDetails);
        if (delivered && purchaseDetails.pendingCompletePurchase) {
          await _iap.completePurchase(purchaseDetails);
        }
      } else if (purchaseDetails.pendingCompletePurchase) {
        await _iap.completePurchase(purchaseDetails);
      }
    }
  }

  Future<bool> _verifyAndDeliverProduct(PurchaseDetails purchaseDetails) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;

    try {
      final token = purchaseDetails.verificationData.serverVerificationData.isNotEmpty
          ? purchaseDetails.verificationData.serverVerificationData
          : (purchaseDetails.purchaseID ?? '${uid}_${purchaseDetails.productID}');

      final callable = _functions.httpsCallable('verifyAndActivateSubscription');
      final res = await callable.call({
        'productId': purchaseDetails.productID,
        'purchaseToken': token,
        'platform': Platform.isIOS ? 'ios' : 'android',
      });

      final tier = (res.data?['tier'] ?? 'gold').toString();

      await AnalyticsService().logPurchaseSuccess(
        tier,
        _getPriceForProductId(purchaseDetails.productID),
        'TRY',
      );

      LogService.i("Product verified & delivered via Cloud Function: $tier -> $uid");
      return true;
    } catch (e) {
      LogService.e("Error verifying/delivering product via Cloud Function", e);
      return false;
    }
  }

  double _getPriceForProductId(String id) {
    switch (id) {
      case 'dengim_gold':
        return 349.99;
      case 'dengim_gold_6ay':
        return 599.99;
      case 'dengim_platinum_3ay':
        return 599.99;
      case 'dengim_platinum_6ay':
        return 999.99;
      default:
        return 0.0;
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}
