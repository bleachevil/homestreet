import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class IapCatalog {
  IapCatalog._();

  static List<Map<String, dynamic>> products = [];

  static Future<void> load() async {
    final raw = await rootBundle.loadString('assets/data/iap_products.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    products = (json['content_packs'] as List).cast<Map<String, dynamic>>();
  }

  static Set<String> get productIds =>
      products.map((p) => p['id'] as String).toSet();

  static Future<bool> initPurchases() async {
    return InAppPurchase.instance.isAvailable();
  }

  static Future<void> queryProducts() async {
    final response = await InAppPurchase.instance.queryProductDetails(productIds);
    if (response.error != null) {
      throw Exception(response.error!.message);
    }
    _details = response.productDetails;
  }

  static List<ProductDetails> _details = [];
  static List<ProductDetails> get details => _details;

  static Future<void> buy(ProductDetails details) async {
    final param = PurchaseParam(productDetails: details);
    await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
  }

  static Future<void> restore() async {
    await InAppPurchase.instance.restorePurchases();
  }
}