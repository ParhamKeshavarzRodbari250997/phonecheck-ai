import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../core/billing_config.dart';
import 'api_client.dart';

/// Minimal Google Play Billing wiring: restore + purchase stream sync tokens to Django.
class BillingService {
  BillingService(this.api);

  final ApiClient api;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;

  static bool get supportedOnPlatform => !kIsWeb && Platform.isAndroid;

  Future<void> startListening() async {
    if (!supportedOnPlatform) return;
    final ok = await _iap.isAvailable();
    if (!ok) return;
    await _purchaseSub?.cancel();
    _purchaseSub = _iap.purchaseStream.listen(_onPurchases);
  }

  Future<void> restoreAndSync() async {
    if (!supportedOnPlatform) return;
    if (!await _iap.isAvailable()) return;
    await _iap.restorePurchases();
  }

  Future<void> buyMonthlySubscription() async {
    if (!supportedOnPlatform) {
      debugPrint('[billing] Purchases supported on Android only in this build.');
      return;
    }
    final ok = await _iap.isAvailable();
    if (!ok) throw Exception('Billing is not available on this device.');

    final response = await _iap.queryProductDetails({BillingConfig.monthlySubscriptionAndroid});
    ProductDetails? product;
    for (final p in response.productDetails) {
      if (p.id == BillingConfig.monthlySubscriptionAndroid) {
        product = p;
        break;
      }
    }
    final toBuy = product ?? (response.productDetails.isNotEmpty ? response.productDetails.first : null);

    if (toBuy == null) {
      throw Exception(
        'Monthly subscription product not loaded. Check Play Console (${BillingConfig.monthlySubscriptionAndroid}) '
        'and that the APK is signed for a testing track.',
      );
    }

    final param = PurchaseParam(productDetails: toBuy);
    final started = await _iap.buyNonConsumable(purchaseParam: param);
    if (!started) {
      throw Exception('Could not start purchase flow.');
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      switch (p.status) {
        case PurchaseStatus.pending:
          break;
        case PurchaseStatus.error:
          debugPrint('[billing] error: ${p.error}');
          break;
        case PurchaseStatus.canceled:
          debugPrint('[billing] canceled ${p.productID}');
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final raw = (p.verificationData.serverVerificationData).trim();
          final token = _extractPurchaseToken(raw);
          if (token == null || token.length < 8) {
            debugPrint('[billing] missing purchase token');
            break;
          }
          try {
            await api.syncGoogleSubscriptionPurchase(purchaseToken: token);
          } catch (e, st) {
            debugPrint('[billing] sync failed $e\n$st');
            break;
          }
          try {
            if (p.pendingCompletePurchase) {
              await _iap.completePurchase(p);
            }
          } catch (e, st) {
            debugPrint('[billing] completePurchase $e\n$st');
          }
          break;
      }
    }
  }

  /// Android serverVerificationData is usually JSON with `purchaseToken`.
  static String? _extractPurchaseToken(String raw) {
    if (raw.isEmpty) return null;
    try {
      final m = jsonDecode(raw);
      if (m is Map) {
        final t = m['purchaseToken'] ?? m['token'];
        if (t is String && t.isNotEmpty) return t.trim();
      }
    } catch (_) {
      /* fall through — treat as opaque token string */
    }
    return raw.trim();
  }

  void dispose() {
    _purchaseSub?.cancel();
    _purchaseSub = null;
  }
}
